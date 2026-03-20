import gleam/erlang/process
import gleam/list
import saga_worker/types.{type BusEvent}

pub opaque type Bus {
  Bus(control: process.Subject(BusCommand))
}

type BusCommand {
  Publish(BusEvent)
  Subscribe(process.Subject(BusEvent))
}

pub fn start() -> Bus {
  let ack = process.new_subject()
  process.spawn(fn() {
    let control = process.new_subject()
    process.send(ack, control)
    loop(control, [])
  })
  let control = process.receive_forever(ack)
  Bus(control: control)
}

pub fn publish(bus: Bus, event: BusEvent) -> Nil {
  process.send(bus.control, Publish(event))
}

pub fn subscribe(bus: Bus, subscriber: process.Subject(BusEvent)) -> Nil {
  process.send(bus.control, Subscribe(subscriber))
}

fn loop(
  control: process.Subject(BusCommand),
  subscribers: List(process.Subject(BusEvent)),
) -> Nil {
  case process.receive_forever(control) {
    Publish(event) -> {
      list.each(subscribers, fn(sub) { process.send(sub, event) })
      loop(control, subscribers)
    }
    Subscribe(subscriber) -> {
      loop(control, [subscriber, ..subscribers])
    }
  }
}
