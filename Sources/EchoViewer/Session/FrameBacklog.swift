/// Whether a frame taken to be decoded is drawn: not while two or more newer ones wait behind it, so a burst after a
/// stall drains at once and the screen shows the newest picture. Frames that arrive in pairs, as Wi-Fi delivers them,
/// are both drawn, a refresh apart, rather than every other one skipped. Every frame is decoded either way, as the next
/// is made from it; only a key frame lets the queue leave out those before it. A backlog that never drains, as when
/// frames come faster than this device decodes them, still draws one every so often, and once it runs deep the Mac is
/// asked for a key frame, which takes the place of every frame waiting.
enum FrameBacklog {
  // Frames waiting behind one that make a backlog: a stall's, not a pair the network delivered together.
  private static let backlog = 2
  // The longest the picture goes undrawn while frames keep coming: a backlog that never drains still shows ten
  // pictures a second.
  static let longestUndrawn = Duration.milliseconds(100)
  // Frames waiting that say the decoder can't keep up: half a second of the Mac's at sixty a second.
  private static let deep = 30

  /// Whether a frame is drawn.
  ///
  /// - Parameters:
  ///   - waiting: How many frames wait behind it.
  ///   - undrawn: How long since a frame was last drawn; nil for none yet.
  /// - Returns: Whether it is drawn: not when two or more newer ones wait, unless the picture has gone undrawn for
  ///   ``longestUndrawn``.
  static func draws(behind waiting: Int, undrawn: Duration?) -> Bool {
    waiting < backlog || undrawn.map { $0 >= longestUndrawn } ?? true
  }

  // Frames waiting that say the decoder stopped: two seconds of the Mac's. What arrives then, until a key frame, isn't
  // kept, so a decoder held up can't make the frames waiting for it grow without end.
  private static let most = 120

  /// Whether so many frames wait that the decoder has stopped, and what arrives until a key frame is left out.
  ///
  /// - Parameter waiting: How many frames wait.
  /// - Returns: Whether they do.
  static func full(_ waiting: Int) -> Bool {
    waiting >= most
  }

  /// Whether so many frames wait that the decoder can't keep up, and a key frame is to be asked for in their place.
  ///
  /// - Parameter waiting: How many frames wait.
  /// - Returns: Whether they do.
  static func overruns(_ waiting: Int) -> Bool {
    waiting >= deep
  }
}
