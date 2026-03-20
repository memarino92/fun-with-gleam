# web_app

A simple Gleam web app using Wisp + Mist.

## Prerequisites

- Erlang/OTP (Debian 13: `sudo apt install erlang-dev rebar3`)
- Gleam (`gleam --version`)

## Run

```sh
cd web_app
gleam run
```

Then open:

- `http://localhost:8000/`
- `http://localhost:8000/hello/World`
- `http://localhost:8000/api/status`

## Test

```sh
cd web_app
gleam test
```

## Project layout

- `src/web_app.gleam` — app entrypoint and server startup
- `src/web_app/router.gleam` — route matching and handlers
- `src/web_app/web.gleam` — middleware stack
- `test/web_app_test.gleam` — request/response tests with `wisp/simulate`
- `priv/static/` — static files served under `/static`

## Tweak ideas

- Add a `POST /api/echo` endpoint using `wisp.require_json`
- Add form handling with `wisp.require_form`
- Move the secret key base into an environment variable for production
