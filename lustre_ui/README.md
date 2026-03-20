# lustre_ui

A simple Gleam + Lustre frontend app to learn the MVU (Model-View-Update) pattern.

## What it includes

- Text input bound to model state (`name`)
- Counter with increment/decrement/reset
- Small set of unit tests for `init` and `update`

## Run in development mode

```sh
cd lustre_ui
gleam run -m lustre/dev start
```

Then open the local URL printed by the dev server (typically `http://localhost:1234`).

## Run tests

```sh
cd lustre_ui
gleam test
```

## Project layout

- `src/lustre_ui.gleam` — app model, messages, update, view, and startup
- `assets/style.css` — basic styling
- `test/lustre_ui_test.gleam` — unit tests for state transitions

## Next tweaks to try

- Add a `step` value and make buttons change by step size
- Add validation (e.g. disallow empty names)
- Add another message that toggles dark/light CSS class
