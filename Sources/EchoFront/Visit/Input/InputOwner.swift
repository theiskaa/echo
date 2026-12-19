/// The input a visit's files are written through, set once the visit made it, and kept as long as what the visit
/// brings may still be written: even once the visit was left, so what it brings is judged by its own let goes.
@MainActor
final class InputOwner {
  /// The input; none until the visit made it.
  weak var input: VisitInput?
}
