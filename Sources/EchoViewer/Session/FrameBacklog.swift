/// Whether a frame taken to be decoded is drawn: not while two or more newer ones wait behind it, so a burst after a
/// stall drains at once and the screen shows the newest picture. Frames that arrive in pairs, as Wi-Fi delivers them,
/// are both drawn, a refresh apart, rather than every other one skipped. Every frame is decoded either way, as the next
/// is made from it; only a key frame lets the queue leave out those before it.
enum FrameBacklog {
  // Frames waiting behind one that make a backlog: a stall's, not a pair the network delivered together.
  private static let backlog = 2

  /// Whether a frame is drawn.
  ///
  /// - Parameter waiting: How many frames wait behind it.
  /// - Returns: Whether it is drawn: not when two or more newer ones wait.
  static func draws(behind waiting: Int) -> Bool {
    waiting < backlog
  }
}
