import crud_api/db
import crud_api/web
import gleam/dynamic/decode
import gleam/http
import gleam/int
import gleam/json
import gleam/option
import wisp.{type Request, type Response}

pub fn handle_request(req: Request) -> Response {
  handle_request_with_db(req, db.default_db_path())
}

pub fn handle_request_with_db(req: Request, db_path: String) -> Response {
  use req <- web.middleware(req)

  let assert Ok(Nil) = db.init(db_path)

  case wisp.path_segments(req) {
    ["api", "items"] -> {
      case req.method {
        http.Get -> list_items(db_path)
        http.Post -> create_item(req, db_path)
        _ -> wisp.method_not_allowed(allowed: [http.Get, http.Post])
      }
    }
    ["api", "items", item_id] -> {
      case int.parse(item_id) {
        Ok(id) -> route_item_by_method(req, db_path, id)
        Error(_) -> wisp.bad_request("Invalid item id")
      }
    }
    _ -> wisp.not_found()
  }
}

fn route_item_by_method(req: Request, db_path: String, id: Int) -> Response {
  case req.method {
    http.Get -> get_item(db_path, id)
    http.Put -> update_item(req, db_path, id)
    http.Delete -> delete_item(db_path, id)
    _ -> wisp.method_not_allowed(allowed: [http.Get, http.Put, http.Delete])
  }
}

fn list_items(db_path: String) -> Response {
  case db.list_items(db_path) {
    Ok(items) -> {
      let body =
        json.array(from: items, of: item_json)
        |> json.to_string
      wisp.json_response(body, 200)
    }
    Error(_) -> wisp.internal_server_error()
  }
}

fn get_item(db_path: String, id: Int) -> Response {
  case db.get_item(db_path, id) {
    Ok(option.Some(item)) -> {
      let body = item |> item_json |> json.to_string
      wisp.json_response(body, 200)
    }
    Ok(option.None) -> wisp.not_found()
    Error(_) -> wisp.internal_server_error()
  }
}

fn create_item(req: Request, db_path: String) -> Response {
  use <- wisp.require_method(req, http.Post)
  use body <- wisp.require_json(req)

  case decode.run(body, create_item_decoder()) {
    Ok(name) -> {
      case db.create_item(db_path, name) {
        Ok(item) -> {
          let body = item |> item_json |> json.to_string
          wisp.json_response(body, 201)
        }
        Error(_) -> wisp.internal_server_error()
      }
    }
    Error(_) -> wisp.bad_request("Body must be JSON with field 'name'")
  }
}

fn update_item(req: Request, db_path: String, id: Int) -> Response {
  use <- wisp.require_method(req, http.Put)
  use body <- wisp.require_json(req)

  case decode.run(body, update_item_decoder()) {
    Ok(#(name, done)) -> {
      case db.update_item(db_path, id, name, done) {
        Ok(True) -> get_item(db_path, id)
        Ok(False) -> wisp.not_found()
        Error(_) -> wisp.internal_server_error()
      }
    }
    Error(_) -> wisp.bad_request("Body must be JSON with fields 'name' and 'done'")
  }
}

fn delete_item(db_path: String, id: Int) -> Response {
  case db.delete_item(db_path, id) {
    Ok(True) -> wisp.no_content()
    Ok(False) -> wisp.not_found()
    Error(_) -> wisp.internal_server_error()
  }
}

fn item_json(item: db.Item) -> json.Json {
  let db.Item(id:, name:, done:) = item
  json.object([
    #("id", json.int(id)),
    #("name", json.string(name)),
    #("done", json.bool(done)),
  ])
}

fn create_item_decoder() -> decode.Decoder(String) {
  use name <- decode.field("name", decode.string)
  decode.success(name)
}

fn update_item_decoder() -> decode.Decoder(#(String, Bool)) {
  use name <- decode.field("name", decode.string)
  use done <- decode.field("done", decode.bool)
  decode.success(#(name, done))
}
