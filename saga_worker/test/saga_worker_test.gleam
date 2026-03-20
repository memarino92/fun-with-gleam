import gleeunit
import gleam/option
import saga_worker/store

pub fn main() -> Nil {
  gleeunit.main()
}

const test_db = "data/saga_worker_test.sqlite3"

pub fn store_register_and_resume_test() {
  let assert Ok(Nil) = store.reset(test_db)
  let assert Ok(Nil) = store.register_run(test_db, "run-1", ["a", "b", "c"])

  let assert Ok(runs) = store.list_unfinished_runs(test_db)
  assert runs == ["run-1"]

  let assert Ok(option.Some(#(position, name))) =
    store.next_pending_item(test_db, "run-1")
  assert position == 0
  assert name == "a"

  let assert Ok(Nil) = store.mark_item_created(test_db, "run-1", 0)
  let assert Ok(option.Some(#(next_position, next_name))) =
    store.next_pending_item(test_db, "run-1")
  assert next_position == 1
  assert next_name == "b"
}

pub fn store_retry_and_complete_test() {
  let assert Ok(Nil) = store.reset(test_db)
  let assert Ok(Nil) = store.register_run(test_db, "run-2", ["x"])

  let assert Ok(retries) = store.mark_retry(test_db, "run-2", "temporary failure")
  assert retries >= 1

  let assert Ok(Nil) = store.mark_item_created(test_db, "run-2", 0)
  let assert Ok(option.None) = store.next_pending_item(test_db, "run-2")

  let assert Ok(Nil) = store.mark_completed(test_db, "run-2")
}
