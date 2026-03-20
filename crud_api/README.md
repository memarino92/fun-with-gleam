# crud_api

A minimal CRUD API using Gleam + Wisp + SQLite (`sqlight`).

## Run

```sh
cd crud_api
gleam run
```

Server runs on `http://127.0.0.1:8010`.

## Endpoints

- `GET /api/items` — list items
- `GET /api/items/:id` — get one item
- `POST /api/items` — create item, JSON: `{ "name": "Buy milk" }`
- `PUT /api/items/:id` — update item, JSON: `{ "name": "Buy milk", "done": true }`
- `DELETE /api/items/:id` — delete item

## Quick curl examples

```sh
curl -s http://127.0.0.1:8010/api/items
curl -s -X POST http://127.0.0.1:8010/api/items -H 'content-type: application/json' -d '{"name":"Learn Gleam"}'
curl -s -X PUT http://127.0.0.1:8010/api/items/1 -H 'content-type: application/json' -d '{"name":"Learn Gleam deeply","done":true}'
curl -i -X DELETE http://127.0.0.1:8010/api/items/1
```

## Database notes

- SQLite file is `data/crud_api.sqlite3`.
- Schema initialization is in `src/crud_api/db.gleam` (`init`).
- The API opens a DB connection per request using `sqlight.with_connection`.

## Test

```sh
cd crud_api
gleam test
```
