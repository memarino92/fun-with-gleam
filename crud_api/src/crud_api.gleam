import gleam/erlang/process
import crud_api/db
import crud_api/router
import mist
import wisp
import wisp/wisp_mist

pub fn main() {
  wisp.configure_logger()

  let db_path = db.default_db_path()
  let assert Ok(Nil) = db.init(db_path)

  let secret_key_base = wisp.random_string(64)
  let assert Ok(_) =
    wisp_mist.handler(router.handle_request, secret_key_base)
    |> mist.new
    |> mist.port(8010)
    |> mist.start

  process.sleep_forever()
}
