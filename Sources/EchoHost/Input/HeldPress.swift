/// The viewer's primary press as this Mac posted it and still holds it: its number among the primary presses taken
/// this session, and the drag pasteboard's change count read just before its down was posted, in turn with the input
/// before it, so only a drag begun under this very press changes that count.
struct HeldPress: Equatable, Sendable {
  /// Its number among the primary presses taken this session, from 1.
  let number: Int
  /// The drag pasteboard's change count as it went down.
  let count: Int
}
