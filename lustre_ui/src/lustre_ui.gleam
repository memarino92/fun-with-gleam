import gleam/int
import lustre
import lustre/attribute
import lustre/element/html
import lustre/event

pub type Model {
  Model(name: String, count: Int)
}

pub type Msg {
  SetName(String)
  Increment
  Decrement
  Reset
}

pub fn main() -> Nil {
  let assert Ok(_) =
    lustre.simple(init, update, view)
    |> lustre.start("#app", Nil)
  Nil
}

pub fn init(_arg: Nil) -> Model {
  Model(name: "friend", count: 0)
}

pub fn update(model: Model, msg: Msg) -> Model {
  case model, msg {
    Model(name: _, count:), SetName(new_name) -> Model(name: new_name, count:)
    Model(name:, count:), Increment -> Model(name:, count: count + 1)
    Model(name:, count:), Decrement -> Model(name:, count: count - 1)
    Model(name:, count: _), Reset -> Model(name:, count: 0)
  }
}

pub fn view(model: Model) {
  html.main(
    [attribute.class("container")],
    [
      html.h1([], [html.text("Lustre Playground")]),
      html.p([], [html.text("Edit code in src/lustre_ui.gleam and refresh.")]),
      html.label([], [html.text("Name")]),
      html.input([
        attribute.value(model.name),
        attribute.placeholder("Type your name"),
        event.on_input(SetName),
      ]),
      html.p([], [html.text("Hello, " <> model.name <> " 👋")]),
      html.h2([], [html.text("Counter: " <> int.to_string(model.count))]),
      html.div(
        [attribute.class("row")],
        [
          html.button([event.on_click(Decrement)], [html.text("-1")]),
          html.button([event.on_click(Increment)], [html.text("+1")]),
          html.button([event.on_click(Reset)], [html.text("Reset")]),
        ],
      ),
    ],
  )
}
