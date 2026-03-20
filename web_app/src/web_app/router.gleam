import gleam/http.{Get}
import gleam/json
import web_app/web
import wisp.{type Request, type Response}

pub fn handle_request(req: Request) -> Response {
  use req <- web.middleware(req)
  case wisp.path_segments(req) {
    [] -> home(req)
    ["hello", name] -> hello(req, name)
    ["api", "status"] -> api_status(req)
    _ -> wisp.not_found()
  }
}

fn home(req: Request) -> Response {
  use <- wisp.require_method(req, Get)
  let html =
    "<!DOCTYPE html>
<html lang=\"en\">
<head>
  <meta charset=\"UTF-8\">
  <meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">
  <title>fun-with-gleam</title>
  <link rel=\"stylesheet\" href=\"/static/style.css\">
</head>
<body>
  <h1>Hello from Gleam + Wisp!</h1>
  <p>This is a minimal starter app to explore Gleam web development.</p>
  <ul>
    <li><a href=\"/hello/World\">/hello/:name</a> — personalised greeting</li>
    <li><a href=\"/api/status\">/api/status</a> — JSON health check</li>
  </ul>
</body>
</html>"
  wisp.html_response(html, 200)
}

fn hello(req: Request, name: String) -> Response {
  use <- wisp.require_method(req, Get)
  let html =
    "<!DOCTYPE html>
<html lang=\"en\">
<head><meta charset=\"UTF-8\"><title>Hello</title><link rel=\"stylesheet\" href=\"/static/style.css\"></head>
<body>
  <h1>Hello, "
    <> wisp.escape_html(name)
    <> "!</h1>
  <p><a href=\"/\">← Back home</a></p>
</body>
</html>"
  wisp.html_response(html, 200)
}

fn api_status(req: Request) -> Response {
  use <- wisp.require_method(req, Get)
  let body =
    json.object([
      #("status", json.string("ok")),
      #("app", json.string("web_app")),
    ])
    |> json.to_string
  wisp.json_response(body, 200)
}
