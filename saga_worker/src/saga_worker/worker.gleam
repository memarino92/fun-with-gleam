import gleam/erlang/process
import gleam/list
import gleam/option
import gleam/string
import saga_worker/bus
import saga_worker/store
import saga_worker/types.{ResumePending, StartBatch, type BusEvent}

pub type WorkerConfig {
  WorkerConfig(
    bus: bus.Bus,
    db_path: String,
    crud_api_base_url: String,
    max_retries: Int,
  )
}

pub fn start(
  config: WorkerConfig,
  create_item: fn(String, String) -> Result(Nil, String),
) -> process.Pid {
  let ready = process.new_subject()

  let pid = process.spawn(fn() {
    let assert Ok(Nil) = store.init(config.db_path)

    let bus_inbox = process.new_subject()
    bus.subscribe(config.bus, bus_inbox)
    process.send(ready, Nil)

    resume_pending_runs(config, create_item)
    loop(config, create_item, bus_inbox)
  })

  let _ = process.receive_forever(ready)
  pid
}

fn loop(
  config: WorkerConfig,
  create_item: fn(String, String) -> Result(Nil, String),
  bus_inbox: process.Subject(BusEvent),
) -> Nil {
  case process.receive_forever(bus_inbox) {
    StartBatch(run_id:, item_names:) -> {
      let _ = store.register_run(config.db_path, run_id, item_names)
      run_until_blocked(config, create_item, run_id)
      loop(config, create_item, bus_inbox)
    }

    ResumePending -> {
      resume_pending_runs(config, create_item)
      loop(config, create_item, bus_inbox)
    }
  }
}

fn resume_pending_runs(
  config: WorkerConfig,
  create_item: fn(String, String) -> Result(Nil, String),
) -> Nil {
  case store.list_unfinished_runs(config.db_path) {
    Ok(runs) ->
      list.each(runs, fn(run_id) { run_until_blocked(config, create_item, run_id) })
    Error(_) -> Nil
  }
}

fn run_until_blocked(
  config: WorkerConfig,
  create_item: fn(String, String) -> Result(Nil, String),
  run_id: String,
) -> Nil {
  case store.next_pending_item(config.db_path, run_id) {
    Error(_) -> {
      process.sleep(1000)
      run_until_blocked(config, create_item, run_id)
    }

    Ok(option.None) -> {
      let _ = store.mark_completed(config.db_path, run_id)
      Nil
    }

    Ok(option.Some(#(position, item_name))) -> {
      case try_create_item(config, create_item, run_id, item_name) {
        Ok(Nil) -> {
          let _ = store.mark_item_created(config.db_path, run_id, position)
          run_until_blocked(config, create_item, run_id)
        }

        Error(error_message) -> {
          case store.mark_retry(config.db_path, run_id, error_message) {
            Ok(retries) if retries <= config.max_retries -> {
              process.sleep(retries * 1000)
              run_until_blocked(config, create_item, run_id)
            }
            Ok(_) -> {
              let _ = store.mark_failed(config.db_path, run_id, error_message)
              Nil
            }
            Error(_) -> {
              process.sleep(1000)
              run_until_blocked(config, create_item, run_id)
            }
          }
        }
      }
    }
  }
}

fn try_create_item(
  config: WorkerConfig,
  create_item: fn(String, String) -> Result(Nil, String),
  run_id: String,
  item_name: String,
) -> Result(Nil, String) {
  case item_name {
    "poison-never" -> Error("Simulated permanent poison-message failure")

    "poison-once" -> {
      case store.get_retry_count(config.db_path, run_id) {
        Ok(0) -> Error("Simulated transient poison-message failure")
        Ok(_) -> create_item(config.crud_api_base_url, "recovered-from-poison")
        Error(_) -> Error("Could not read retry count")
      }
    }

    _ -> {
      case string.starts_with(item_name, "poison-never:") {
        True -> Error("Simulated permanent poison-message failure")
        False -> {
          case string.starts_with(item_name, "poison-once:") {
            True -> {
              case store.get_retry_count(config.db_path, run_id) {
                Ok(0) -> Error("Simulated transient poison-message failure")
                Ok(_) -> create_item(config.crud_api_base_url, item_name)
                Error(_) -> Error("Could not read retry count")
              }
            }
            False -> create_item(config.crud_api_base_url, item_name)
          }
        }
      }
    }
  }
}