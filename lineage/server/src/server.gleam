import engine.{work, Book}
import gleam/io

pub fn main() {
  let w = work(id: "ol:OL123W", title: "Solaris", kind: Book, creator: "Stanisław Lem", year: Some(1961), tags: ["sci-fi", "philosophy"])
  io.debug(w)
  io.println("server compiles: engine shared from Erlang target")
}
