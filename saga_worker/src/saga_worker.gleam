import gleam/erlang/process
import saga_worker/bus
import saga_worker/crud_client
import saga_worker/store
import saga_worker/types.{StartBatch}
import saga_worker/worker

pub fn main() {
  let bus = bus.start()

  let config =
    worker.WorkerConfig(
      bus: bus,
      db_path: store.default_db_path(),
      crud_api_base_url: "http://127.0.0.1:8010",
      max_retries: 2,
    )

  let _worker = worker.start(config, crud_client.create_item)

  bus.publish(
    bus,
    StartBatch(
      run_id: "demo-run-1",
      item_names: ["alpha", "beta", "gamma"],
    ),
  )

  bus.publish(
    bus,
    StartBatch(
      run_id: "demo-run-poison-once",
      item_names: ["first-ok", "poison-once", "after-retry"],
    ),
  )

  bus.publish(
    bus,
    StartBatch(
      run_id: "demo-run-poison-never",
      item_names: ["will-create", "poison-never", "never-reached"],
    ),
  )

  process.sleep_forever()
}
