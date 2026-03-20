import gleeunit
import gleam/http
import gleam/string
import web_app/router
import wisp/simulate

pub fn main() -> Nil {
  gleeunit.main()
}

pub fn home_route_test() {
  let response =
    simulate.browser_request(http.Get, "/")
    |> router.handle_request

  assert response.status == 200
  assert simulate.read_body(response) |> string.contains("Hello from Gleam + Wisp!")
}

pub fn hello_route_test() {
  let response =
    simulate.browser_request(http.Get, "/hello/Michael")
    |> router.handle_request

  assert response.status == 200
  assert simulate.read_body(response) |> string.contains("Hello, Michael!")
}

pub fn api_status_route_test() {
  let response =
    simulate.request(http.Get, "/api/status")
    |> router.handle_request

  assert response.status == 200
  assert response.headers == [#("content-type", "application/json; charset=utf-8")]
  assert simulate.read_body(response) == "{\"status\":\"ok\",\"app\":\"web_app\"}"
}

pub fn not_found_route_test() {
  let response =
    simulate.request(http.Get, "/does-not-exist")
    |> router.handle_request

  assert response.status == 404
}
