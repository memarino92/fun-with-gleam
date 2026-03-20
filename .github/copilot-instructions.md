# Copilot Instructions for Gleam Playground Projects

This repository contains multiple small Gleam projects for learning.

## Workspace conventions

- Keep each experiment in its own subdirectory under the repo root.
- Treat `/home/michael/projects/fun-with-gleam` as the mono-repo root.
- Do not scaffold a Gleam project directly at the repo root.

## Projects in this repo

### `web_app`

- Language target: `erlang`.
- Entry module: `web_app/src/web_app.gleam`.
- Routes: `web_app/src/web_app/router.gleam`.
- Middleware: `web_app/src/web_app/web.gleam`.
- Tests: `web_app/test/web_app_test.gleam`.

### `lustre_ui`

- Language target: `javascript`.
- Entry module: `lustre_ui/src/lustre_ui.gleam`.
- Assets directory: `lustre_ui/assets`.
- Tests: `lustre_ui/test/lustre_ui_test.gleam`.
- Development server: `gleam run -m lustre/dev start`.

### `crud_api`

- Language target: `erlang`.
- Entry module: `crud_api/src/crud_api.gleam`.
- Router: `crud_api/src/crud_api/router.gleam`.
- Database module: `crud_api/src/crud_api/db.gleam`.
- Database file: `crud_api/data/crud_api.sqlite3`.
- Tests: `crud_api/test/crud_api_test.gleam`.

### `saga_worker`

- Language target: `erlang`.
- Entry module: `saga_worker/src/saga_worker.gleam`.
- Bus module: `saga_worker/src/saga_worker/bus.gleam`.
- Worker module: `saga_worker/src/saga_worker/worker.gleam`.
- Persistence module: `saga_worker/src/saga_worker/store.gleam`.
- Database file: `saga_worker/data/saga_worker.sqlite3`.
- Tests: `saga_worker/test/saga_worker_test.gleam`.

## Gleam + Wisp patterns to follow

- Use `wisp` as the web framework and `mist` as the HTTP server.
- Import Mist adapter as module `wisp/wisp_mist`.
- In this environment, server startup is:
  - `wisp_mist.handler(handler, secret_key_base)`
  - `|> mist.new`
  - `|> mist.port(8000)`
  - `|> mist.start`
- Use middleware composition with `use <-` in `web.gleam`.
- Route with `case wisp.path_segments(req)`.

## Testing approach

- Use `wisp/simulate` for request/response tests.
- Keep tests fast and pure (no live server required).
- Cover at least:
  - success path (`/`)
  - parameterized route (`/hello/:name`)
  - JSON route (`/api/status`)
  - 404 route

## Static assets

- Store static files in `priv/static` inside each project.
- Serve static files with:
  - `wisp.serve_static(req, under: "/static", from: "priv/static")`

## Gleam + Lustre patterns to follow

- Use `lustre.simple(init, update, view)` for simple UI demos.
- Start client apps with `lustre.start("#app", Nil)`.
- Keep app structure as:
  - `type Model`
  - `type Msg`
  - `init`
  - `update`
  - `view`
- Keep `update` pure and unit test `init` + `update` directly.
- Put frontend static files in `assets/` for `lustre_dev_tools`.

## Safety and clarity

- For demos, `wisp.random_string(64)` is acceptable.
- For production-like examples, read secret key base from environment.
- Prefer minimal, readable code over abstractions in learning projects.

## Database patterns

- For local learning projects, use SQLite via `sqlight`.
- Keep schema creation in a dedicated module (`db.gleam`) via an `init` function.
- Open DB connections with `sqlight.with_connection` inside request handlers.
- Use parameterized SQL through `sqlight.query(..., with: [...])`.

## Orchestration patterns

- Model background work as long-lived processes (`process.spawn` + message loop).
- Prefer explicit message types over reflection/container magic.
- Keep side effects at process boundaries (HTTP adapters, DB store modules).
- Persist workflow progress after each step to support crash recovery/resume.
- On startup, enqueue resume messages from persisted unfinished runs.

## Keep this file up to date

When adding new Gleam projects or discovering version/API differences, update this file with:

- the exact project layout
- known package/API gotchas
- tested run/test commands

## Known package/API gotchas (this environment)

- `wisp/wisp_mist` is a module path inside package `wisp`.
- For `web_app`, server startup uses `mist.start` (not `mist.start_http`).
- Lustre dev server may require Linux file-watching tools; on Debian install `inotify-tools` if needed.
- `sqlight.exec` does not take query parameters; use `sqlight.query` for parameterized SQL.
