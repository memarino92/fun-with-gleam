import gleeunit
import lustre_ui

pub fn main() -> Nil {
  gleeunit.main()
}

pub fn init_test() {
  let model = lustre_ui.init(Nil)

  assert model == lustre_ui.Model(name: "friend", count: 0)
}

pub fn increment_test() {
  let model = lustre_ui.Model(name: "Ada", count: 1)
  let updated = lustre_ui.update(model, lustre_ui.Increment)

  assert updated == lustre_ui.Model(name: "Ada", count: 2)
}

pub fn set_name_test() {
  let model = lustre_ui.Model(name: "friend", count: 5)
  let updated = lustre_ui.update(model, lustre_ui.SetName("Michael"))

  assert updated == lustre_ui.Model(name: "Michael", count: 5)
}

pub fn reset_test() {
  let model = lustre_ui.Model(name: "friend", count: 42)
  let updated = lustre_ui.update(model, lustre_ui.Reset)

  assert updated == lustre_ui.Model(name: "friend", count: 0)
}
