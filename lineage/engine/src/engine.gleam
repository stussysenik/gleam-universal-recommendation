import gleam/int
import gleam/string

/// Pure, target-agnostic core. Compiles to both Erlang and JavaScript.
///
/// This module is the proof-of-concept that a single Gleam library can be
/// shared between the Wisp server (Erlang target) and the Lustre client
/// (JavaScript target). If this compiles for both, the full scoring engine
/// lives here and is written exactly once.

/// Returns a human-readable lineage label for a given relationship reason.
pub fn reason_label(reason: Reason) -> String {
  case reason {
    SharedTag(tag) -> "shared tag: " <> tag
    SharedCreator -> "same creator"
    EraProximity(years) -> "born " <> int.to_string(years) <> " years apart"
    DirectInfluence -> "direct influence"
  }
}

/// The reasons two works can be linked. Every edge in the lineage graph
/// carries one or more of these so the UI can explain *why* — the core
/// product differentiator: transparent, not a black box.
pub type Reason {
  SharedTag(String)
  SharedCreator
  EraProximity(Int)
  DirectInfluence
}

/// The universal unit of recommendation. Every data source normalizes into
/// this one type, so the scoring engine is source-agnostic.
pub type Work {
  Work(
    id: String,
    title: String,
    kind: Kind,
    creator: String,
    year: Option(Int),
    tags: List(String),
  )
}

pub type Kind {
  Book
  Movie
  Album
}

/// Option is not in Gleam's standard prelude, so we define the few shapes the
/// engine needs. `None` reads cleaner than `Option(Nil)` at call sites.
pub type Option(a) {
  Some(a)
  None
}

/// Create a Work. A small constructor so both targets build them the same.
pub fn work(
  id id: String,
  title title: String,
  kind kind: Kind,
  creator creator: String,
  year year: Option(Int),
  tags tags: List(String),
) -> Work {
  Work(id:, title:, kind:, creator:, year:, tags:)
}
