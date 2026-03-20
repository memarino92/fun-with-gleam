import gleeunit
import crud_api/db
import crud_api/router
import gleam/http
import gleam/int
import gleam/json
import gleam/string
import wisp/simulate

pub fn main() -> Nil {
  gleeunit.main()
}

const test_db_path = "data/crud_api_test.sqlite3"

pub fn create_and_list_items_test() {
  let assert Ok(Nil) = db.reset(test_db_path)

  let create_response =
    simulate.request(http.Post, "/api/items")
    |> simulate.json_body(json.object([#("name", json.string("Buy milk"))]))
    |> router.handle_request_with_db(test_db_path)

  assert create_response.status == 201

  let list_response =
    simulate.request(http.Get, "/api/items")
    |> router.handle_request_with_db(test_db_path)

  assert list_response.status == 200
  assert simulate.read_body(list_response) |> string.contains("Buy milk")
}

pub fn get_update_delete_item_test() {
  let assert Ok(Nil) = db.reset(test_db_path)
  let assert Ok(created) = db.create_item(test_db_path, "First")
  let db.Item(id:, ..) = created

  let get_response =
    simulate.request(http.Get, "/api/items/" <> int.to_string(id))
    |> router.handle_request_with_db(test_db_path)
  assert get_response.status == 200
  assert simulate.read_body(get_response) |> string.contains("First")

  let update_response =
    simulate.request(http.Put, "/api/items/" <> int.to_string(id))
    |> simulate.json_body(
      json.object([
        #("name", json.string("Updated")),
        #("done", json.bool(True)),
      ]),
    )
    |> router.handle_request_with_db(test_db_path)
  assert update_response.status == 200
  assert simulate.read_body(update_response) |> string.contains("Updated")

  let delete_response =
    simulate.request(http.Delete, "/api/items/" <> int.to_string(id))
    |> router.handle_request_with_db(test_db_path)
  assert delete_response.status == 204
}

pub fn not_found_test() {
  let assert Ok(Nil) = db.reset(test_db_path)

  let response =
    simulate.request(http.Get, "/api/items/9999")
    |> router.handle_request_with_db(test_db_path)

  assert response.status == 404
}
