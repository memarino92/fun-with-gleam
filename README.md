# fun-with-gleam

A monorepo of small Gleam learning projects exploring web apps, frontend UI, APIs, and process orchestration.

## Projects

- `web_app` — Wisp + Mist hello web app (routes, middleware, static files, tests).
- `lustre_ui` — Lustre frontend UI demo with MVU pattern and dev server.
- `crud_api` — SQLite-backed CRUD API using Wisp + sqlight.
- `saga_worker` — long-lived worker + bus + durable saga orchestration calling `crud_api`.

## Prerequisites (Debian 13)

```sh
sudo apt-get install -y erlang-dev rebar3 inotify-tools sqlite3 libsqlite3-dev build-essential
```

Install Gleam (if needed):

```sh
# one-time
mkdir -p ~/.local/bin
# install latest gleam release binary into ~/.local/bin/gleam
```

## Quick start

### 1) Run CRUD API

```sh
cd crud_api
gleam run
```

Runs on `http://127.0.0.1:8010`.

### 2) Run saga worker (in another terminal)

```sh
cd saga_worker
gleam run
```

This publishes demo workflows, calls `crud_api`, persists progress in SQLite, retries failures, and supports resume-on-restart.

### 3) Inspect outcomes

```sh
curl -s http://127.0.0.1:8010/api/items
sqlite3 saga_worker/data/saga_worker.sqlite3 "select run_id,status,retry_count,last_error from saga_runs order by run_id;"
```

## Individual project commands

```sh
cd web_app && gleam test
cd lustre_ui && gleam test
cd crud_api && gleam test
cd saga_worker && gleam test
```

Lustre dev server:

```sh
cd lustre_ui
gleam run -m lustre/dev start
```

## Notes

- Keep each new experiment as its own subdirectory project.
- Root `.github/copilot-instructions.md` captures conventions and known gotchas.
