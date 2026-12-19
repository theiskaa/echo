/// The viewer's primary press as this Mac posted it and still holds it: its number among the primary presses taken
/// this session, the drag pasteboard's change count read just before its down was posted, in turn with the input
/// before it, and whether a drag move of its own followed, with that count unchanged until then, so only a drag begun
/// under this very press, once it moved, changes that count.
struct HeldPress: Equatable, Sendable {
  /// Its number among the primary presses taken this session, from 1.
  let number: Int
  /// The drag pasteboard's change count as it went down.
  let count: Int
  /// Whether this Mac posted a move dragging it, the drag pasteboard's count still as it went down just before the
  /// first: a drag begins only once its press moves.
  var dragged = false
}
