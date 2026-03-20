# saga_worker

This project demonstrates an idiomatic BEAM-style orchestration flow in Gleam:

- A worker process subscribes to a message bus.
- A `StartBatch` message begins a multi-step workflow.
- Each step calls the external `crud_api` (`POST /api/items`).
- Progress is persisted in SQLite so the workflow can resume after restart.
- Failures are retried with backoff and eventually marked as failed.
- Includes built-in poison-message scenarios for retry/recovery and terminal failure.

## Architecture

- `src/saga_worker/bus.gleam` — in-memory pub/sub message bus process.
- `src/saga_worker/worker.gleam` — long-lived orchestration worker process.
- `src/saga_worker/store.gleam` — durable saga state in SQLite.
- `src/saga_worker/crud_client.gleam` — HTTP adapter to `crud_api`.
- `src/saga_worker.gleam` — app entrypoint; boots worker and publishes a demo batch.

## Run the demo

Start the API in one terminal:

```sh
cd crud_api
gleam run
```

Start worker in another terminal:

```sh
cd saga_worker
gleam run
```

This one command publishes three demo runs:

- `demo-run-1` — all steps succeed.
- `demo-run-poison-once` — `poison-once` fails once, retries, then succeeds.
- `demo-run-poison-never` — `poison-never` keeps failing and is eventually marked failed.

Inspect created items:

```sh
curl -s http://127.0.0.1:8010/api/items
```

Inspect saga status directly:

```sh
sqlite3 data/saga_worker.sqlite3 "select run_id,status,retry_count,last_error from saga_runs order by run_id;"
```

## Resumability

Workflow state lives in `data/saga_worker.sqlite3`.

On startup, the worker loads unfinished runs and continues where it left off.

## Test

```sh
cd saga_worker
gleam test
```
