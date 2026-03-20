import gleam/http
import gleam/http/request
import gleam/httpc
import gleam/int
import gleam/json
import gleam/result
import gleam/string

pub fn create_item(base_url: String, name: String) -> Result(Nil, String) {
  let url = base_url <> "/api/items"

  let request_result =
    request.to(url)
    |> result.map(request.set_method(_, http.Post))
    |> result.map(request.prepend_header(_, "content-type", "application/json"))
    |> result.map(request.set_body(_, payload(name)))

  case request_result {
    Error(_) -> Error("Could not build HTTP request")
    Ok(req) -> {
      case httpc.send(req) {
        Ok(response) if response.status == 201 -> Ok(Nil)
        Ok(response) -> Error("CRUD API returned status " <> int.to_string(response.status))
        Error(error) -> Error("HTTP error: " <> string.inspect(error))
      }
    }
  }
}

fn payload(name: String) -> String {
  json.object([#("name", json.string(name))]) |> json.to_string
}
