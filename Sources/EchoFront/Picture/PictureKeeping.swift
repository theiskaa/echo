import EchoViewer

/// Which pictures that reach a picture's layer count, as a front end keeps the last one drawn: a frame that lands after
/// a newer one in the same session, of its generation or a later one, as one the screen never said it showed lands
/// late, is not kept, nor is a frame of the generation awaited from before the display's size changed, which is no
/// picture of the display now. Each frame of the generation awaited counts once however often it is drawn again; the
/// first tells the one waiting, and so does the one that may take the place of the still standing for the picture
/// before (``StillSwap``), which ends the wait. A picture of the generation awaited is kept though it doesn't show yet,
/// so it shows the moment the wait ends; until then it is no picture the person saw, and no still is made of it.
/// Pictures drawn are counted throughout, so whoever makes a small still of the one kept makes none while nothing new
/// was drawn. It holds no picture itself. Pure.
package struct PictureKeeping: Sendable {
  /// What a picture kept tells the one waiting for its generation.
  package enum Tells: Equatable, Sendable {
    /// Nothing: it is of another generation, or a frame already counted.
    case nothing
    /// It is a picture of the generation awaited that may not take the still's place yet.
    case first
    /// It may take the still's place, fading in over it or at once; the wait is over.
    case drawn(fades: Bool)
  }

  /// The frame last kept; nil before any, and once forgotten.
  package private(set) var tag: PictureTag?
  /// The generation awaited; nil while none is.
  package private(set) var awaited: UInt32?
  /// How many pictures were kept so far, which forgetting doesn't reset.
  package private(set) var count = 0
  /// How many sessions began before the one now, which forgetting doesn't reset.
  package private(set) var session = 0
  /// The session the frame kept is of.
  package private(set) var keptSession = 0
  // The newest frame that reached the layer in this session, kept or not.
  private var newest: PictureTag?
  // The last frame of the generation awaited that doesn't count, and every frame before it.
  private var stale: UInt32?
  // The coarsest encoding that may take the still's place; nil for any.
  private var bar: UInt8?
  // How many frames of the generation awaited were counted.
  private var counted = 0

  /// Creates the rule before any picture was drawn.
  package init() {}

  /// A picture of the frame `tag` says reached the layer.
  ///
  /// - Parameter tag: The frame.
  /// - Returns: What it tells, once kept; nil where it isn't kept.
  package mutating func drew(_ tag: PictureTag) -> Tells? {
    if let newest, Self.isOlder(tag, than: newest) {
      return nil
    }
    newest = tag
    if awaited == tag.generation, let stale, tag.frame <= stale {
      return nil
    }
    let again = self.tag.map { $0.generation == tag.generation && $0.frame == tag.frame } ?? false
    self.tag = tag
    keptSession = session
    count += 1
    guard awaited == tag.generation, !again || counted == 0 else {
      return .nothing
    }
    counted += 1
    switch StillSwap.reveal(tag, bar: bar) {
    case .wait:
      return .first
    case .fade:
      awaited = nil
      return .drawn(fades: true)
    case .cut:
      awaited = nil
      return .drawn(fades: false)
    }
  }

  /// Whether the picture kept shows, or may: none of the generation awaited does until one takes the still's place.
  package var shows: Bool {
    tag.map { tag in tag.generation != awaited || stale.map { tag.frame <= $0 } == true } ?? false
  }

  // Whether `tag` is of a frame before `newest`: an earlier frame of its generation, or of an earlier generation, the
  // Mac's numbers going on past their largest as serial numbers do.
  private static func isOlder(_ tag: PictureTag, than newest: PictureTag) -> Bool {
    guard tag.generation == newest.generation else {
      return Int32(bitPattern: tag.generation &- newest.generation) < 0
    }
    return tag.frame < newest.frame
  }

  /// Waits for pictures of `generation`.
  ///
  /// - Parameters:
  ///   - generation: The generation.
  ///   - bar: The coarsest encoding that may take the still's place (``StillSwap/bar(over:detail:)``); nil for any.
  ///   - stale: The last frame of it that doesn't count, and every frame before it; nil for none.
  package mutating func await(_ generation: UInt32, bar: UInt8?, stale: UInt32?) {
    awaited = generation
    self.stale = stale
    self.bar = bar
    counted = 0
  }

  /// Waits no longer for a picture of `generation` that may take the still's place: the wait ends now if one is
  /// drawn, else at the first.
  ///
  /// - Parameter generation: The generation.
  /// - Returns: Whether the wait ended now.
  package mutating func enough(_ generation: UInt32) -> Bool {
    guard awaited == generation else {
      return false
    }
    bar = nil
    guard counted >= 1 else {
      return false
    }
    awaited = nil
    return true
  }

  /// Whether pictures of `generation` are still awaited and none of them has been drawn.
  ///
  /// - Parameter generation: The generation.
  /// - Returns: Whether its first picture is still to come.
  package func awaitsFirst(of generation: UInt32) -> Bool {
    awaited == generation && counted == 0
  }

  /// The last frame of `generation` that reached the layer, or that already didn't count, in this session; nil for
  /// none.
  ///
  /// - Parameter generation: The generation.
  /// - Returns: The frame.
  package func lastFrame(of generation: UInt32) -> UInt32? {
    let newest = newest.flatMap { $0.generation == generation ? $0.frame : nil }
    let stale = awaited == generation ? stale : nil
    return [newest, stale].compactMap(\.self)
      .max()
  }

  /// A new session began, whose Mac may number its generations and frames afresh.
  package mutating func newSession() {
    newest = nil
    session &+= 1
  }

  /// Forgets the frame kept and any generation awaited. The count goes on, and so does the newest frame of the
  /// session, so one that lands late never counts as new.
  package mutating func forget() {
    var empty = PictureKeeping()
    empty.count = count
    empty.session = session
    empty.newest = newest
    self = empty
  }
}
