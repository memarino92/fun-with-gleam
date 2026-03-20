import gleam/dynamic/decode
import gleam/option.{None, Some, type Option}
import gleam/result
import sqlight

pub fn default_db_path() -> String {
  "data/saga_worker.sqlite3"
}

pub fn init(path: String) -> Result(Nil, sqlight.Error) {
  use conn <- sqlight.with_connection(path)
  sqlight.exec(
    "
    create table if not exists saga_runs (
      run_id text primary key,
      status text not null,
      retry_count int not null default 0,
      last_error text
    );

    create table if not exists saga_items (
      run_id text not null,
      position int not null,
      name text not null,
      created int not null default 0,
      primary key (run_id, position)
    );
    ",
    on: conn,
  )
}

pub fn reset(path: String) -> Result(Nil, sqlight.Error) {
  use conn <- sqlight.with_connection(path)
  case sqlight.exec("drop table if exists saga_items; drop table if exists saga_runs;", on: conn) {
    Ok(Nil) -> init(path)
    Error(error) -> Error(error)
  }
}

pub fn register_run(
  path: String,
  run_id: String,
  item_names: List(String),
) -> Result(Nil, sqlight.Error) {
  use conn <- sqlight.with_connection(path)

  case sqlight.exec("begin", on: conn) {
    Error(error) -> Error(error)
    Ok(Nil) -> {
      case sqlight.query(
        "insert or ignore into saga_runs (run_id, status, retry_count, last_error) values (?, 'running', 0, null)",
        on: conn,
        with: [sqlight.text(run_id)],
        expecting: decode.dynamic,
      ) {
        Error(error) -> {
          let _ = sqlight.exec("rollback", on: conn)
          Error(error)
        }
        Ok(_) ->
          case insert_run_items(conn, run_id, 0, item_names) {
            Ok(Nil) -> sqlight.exec("commit", on: conn)
            Error(error) -> {
              let _ = sqlight.exec("rollback", on: conn)
              Error(error)
            }
          }
      }
    }
  }
}

pub fn list_unfinished_runs(path: String) -> Result(List(String), sqlight.Error) {
  use conn <- sqlight.with_connection(path)
  sqlight.query(
    "select run_id from saga_runs where status != 'completed' and status != 'failed' order by run_id asc",
    on: conn,
    with: [],
    expecting: run_id_decoder(),
  )
}

pub fn next_pending_item(
  path: String,
  run_id: String,
) -> Result(Option(#(Int, String)), sqlight.Error) {
  use conn <- sqlight.with_connection(path)
  case sqlight.query(
    "select position, name from saga_items where run_id = ? and created = 0 order by position asc limit 1",
    on: conn,
    with: [sqlight.text(run_id)],
    expecting: pending_item_decoder(),
  ) {
    Ok([item, ..]) -> Ok(Some(item))
    Ok([]) -> Ok(None)
    Error(error) -> Error(error)
  }
}

pub fn mark_item_created(
  path: String,
  run_id: String,
  position: Int,
) -> Result(Nil, sqlight.Error) {
  use conn <- sqlight.with_connection(path)
  sqlight.query(
    "update saga_items set created = 1 where run_id = ? and position = ?",
    on: conn,
    with: [sqlight.text(run_id), sqlight.int(position)],
    expecting: decode.dynamic,
  )
  |> result.map(fn(_) { Nil })
}

pub fn mark_completed(path: String, run_id: String) -> Result(Nil, sqlight.Error) {
  use conn <- sqlight.with_connection(path)
  sqlight.query(
    "update saga_runs set status = 'completed', last_error = null where run_id = ?",
    on: conn,
    with: [sqlight.text(run_id)],
    expecting: decode.dynamic,
  )
  |> result.map(fn(_) { Nil })
}

pub fn mark_retry(
  path: String,
  run_id: String,
  error_message: String,
) -> Result(Int, sqlight.Error) {
  use conn <- sqlight.with_connection(path)
  case sqlight.query(
    "update saga_runs set retry_count = retry_count + 1, last_error = ?, status = 'running' where run_id = ?",
    on: conn,
    with: [sqlight.text(error_message), sqlight.text(run_id)],
    expecting: decode.dynamic,
  ) {
    Error(error) -> Error(error)
    Ok(_) ->
      case sqlight.query(
        "select retry_count from saga_runs where run_id = ?",
        on: conn,
        with: [sqlight.text(run_id)],
        expecting: single_int_decoder(),
      ) {
        Ok([count, ..]) -> Ok(count)
        Ok([]) -> Ok(0)
        Error(error) -> Error(error)
      }
  }
}

pub fn get_retry_count(path: String, run_id: String) -> Result(Int, sqlight.Error) {
  use conn <- sqlight.with_connection(path)
  case sqlight.query(
    "select retry_count from saga_runs where run_id = ?",
    on: conn,
    with: [sqlight.text(run_id)],
    expecting: single_int_decoder(),
  ) {
    Ok([count, ..]) -> Ok(count)
    Ok([]) -> Ok(0)
    Error(error) -> Error(error)
  }
}

pub fn mark_failed(
  path: String,
  run_id: String,
  error_message: String,
) -> Result(Nil, sqlight.Error) {
  use conn <- sqlight.with_connection(path)
  sqlight.query(
    "update saga_runs set status = 'failed', last_error = ? where run_id = ?",
    on: conn,
    with: [sqlight.text(error_message), sqlight.text(run_id)],
    expecting: decode.dynamic,
  )
  |> result.map(fn(_) { Nil })
}

fn insert_run_items(
  conn: sqlight.Connection,
  run_id: String,
  index: Int,
  names: List(String),
) -> Result(Nil, sqlight.Error) {
  case names {
    [] -> Ok(Nil)
    [name, ..rest] ->
      case sqlight.query(
        "insert or ignore into saga_items (run_id, position, name, created) values (?, ?, ?, 0)",
        on: conn,
        with: [sqlight.text(run_id), sqlight.int(index), sqlight.text(name)],
        expecting: decode.dynamic,
      ) {
        Ok(_) -> insert_run_items(conn, run_id, index + 1, rest)
        Error(error) -> Error(error)
      }
  }
}

fn run_id_decoder() -> decode.Decoder(String) {
  use run_id <- decode.field(0, decode.string)
  decode.success(run_id)
}

fn pending_item_decoder() -> decode.Decoder(#(Int, String)) {
  use position <- decode.field(0, decode.int)
  use name <- decode.field(1, decode.string)
  decode.success(#(position, name))
}

fn single_int_decoder() -> decode.Decoder(Int) {
  use value <- decode.field(0, decode.int)
  decode.success(value)
}
