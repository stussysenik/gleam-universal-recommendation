import engine.{reason_label, SharedTag}
import gleam/io

pub fn main() {
  let label = reason_label(SharedTag("sci-fi"))
  io.println("web compiles: engine shared from JS target — " <> label)
}
