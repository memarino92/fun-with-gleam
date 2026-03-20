import gleam/dynamic/decode
import gleam/option.{None, Some, type Option}
import sqlight

pub type Item {
  Item(id: Int, name: String, done: Bool)
}

pub fn default_db_path() -> String {
  "data/crud_api.sqlite3"
}

pub fn init(path: String) -> Result(Nil, sqlight.Error) {
  use conn <- sqlight.with_connection(path)
  sqlight.exec(
    "
    create table if not exists items (
      id integer primary key autoincrement,
      name text not null,
      done integer not null default 0
    );
    ",
    on: conn,
  )
}

pub fn reset(path: String) -> Result(Nil, sqlight.Error) {
  use conn <- sqlight.with_connection(path)
  sqlight.exec(
    "
    drop table if exists items;
    create table items (
      id integer primary key autoincrement,
      name text not null,
      done integer not null default 0
    );
    ",
    on: conn,
  )
}

pub fn list_items(path: String) -> Result(List(Item), sqlight.Error) {
  use conn <- sqlight.with_connection(path)
  sqlight.query(
    "select id, name, done from items order by id asc",
    on: conn,
    with: [],
    expecting: item_decoder(),
  )
}

pub fn get_item(path: String, id: Int) -> Result(Option(Item), sqlight.Error) {
  use conn <- sqlight.with_connection(path)
  let result =
    sqlight.query(
      "select id, name, done from items where id = ?",
      on: conn,
      with: [sqlight.int(id)],
      expecting: item_decoder(),
    )

  case result {
    Ok([item, ..]) -> Ok(Some(item))
    Ok([]) -> Ok(None)
    Error(error) -> Error(error)
  }
}

pub fn create_item(path: String, name: String) -> Result(Item, sqlight.Error) {
  use conn <- sqlight.with_connection(path)

  let insert_result = sqlight.query(
    "insert into items (name, done) values (?, 0)",
    on: conn,
    with: [sqlight.text(name)],
    expecting: decode.dynamic,
  )

  case insert_result {
    Error(error) -> Error(error)
    Ok(_) -> {
      case sqlight.query(
        "select last_insert_rowid()",
        on: conn,
        with: [],
        expecting: single_int_decoder(),
      ) {
        Ok([new_id, ..]) -> {
          case sqlight.query(
            "select id, name, done from items where id = ?",
            on: conn,
            with: [sqlight.int(new_id)],
            expecting: item_decoder(),
          ) {
            Ok([item, ..]) -> Ok(item)
            Ok([]) -> Error(sqlight.SqlightError(sqlight.Notfound, "Inserted item was not found", -1))
            Error(error) -> Error(error)
          }
        }
        Ok([]) -> Error(sqlight.SqlightError(sqlight.Notfound, "Could not read last_insert_rowid", -1))
        Error(error) -> Error(error)
      }
    }
  }
}

pub fn update_item(
  path: String,
  id: Int,
  name: String,
  done: Bool,
) -> Result(Bool, sqlight.Error) {
  use conn <- sqlight.with_connection(path)

  let done_int = case done {
    True -> 1
    False -> 0
  }

  let update_result = sqlight.query(
    "update items set name = ?, done = ? where id = ?",
    on: conn,
    with: [sqlight.text(name), sqlight.int(done_int), sqlight.int(id)],
    expecting: decode.dynamic,
  )

  case update_result {
    Error(error) -> Error(error)
    Ok(_) -> {
      case sqlight.query(
        "select changes()",
        on: conn,
        with: [],
        expecting: single_int_decoder(),
      ) {
        Ok([changed, ..]) -> Ok(changed > 0)
        Ok([]) -> Ok(False)
        Error(error) -> Error(error)
      }
    }
  }
}

pub fn delete_item(path: String, id: Int) -> Result(Bool, sqlight.Error) {
  use conn <- sqlight.with_connection(path)

  let delete_result = sqlight.query(
    "delete from items where id = ?",
    on: conn,
    with: [sqlight.int(id)],
    expecting: decode.dynamic,
  )

  case delete_result {
    Error(error) -> Error(error)
    Ok(_) -> {
      case sqlight.query(
        "select changes()",
        on: conn,
        with: [],
        expecting: single_int_decoder(),
      ) {
        Ok([changed, ..]) -> Ok(changed > 0)
        Ok([]) -> Ok(False)
        Error(error) -> Error(error)
      }
    }
  }
}

fn item_decoder() -> decode.Decoder(Item) {
  use id <- decode.field(0, decode.int)
  use name <- decode.field(1, decode.string)
  use done_int <- decode.field(2, decode.int)
  decode.success(Item(id:, name:, done: done_int != 0))
}

fn single_int_decoder() -> decode.Decoder(Int) {
  use value <- decode.field(0, decode.int)
  decode.success(value)
}
