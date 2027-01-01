import CoreGraphics
import EchoWire

/// What covers the stage's picture while it changes generation and while it shows only a part of the display: the
/// still of the part shown before, standing where it showed until the new generation's pictures take its place, the
/// last picture of the whole display under everything, and whether the layer the pictures are drawn in shows. Pure,
/// over any kind of still, so what shows at each step can be worked out without a screen.
///
/// The display stays covered whenever a picture of the whole of it was ever had: a still of the whole display becomes
/// the whole picture the moment it is made, before anything can take its place, and the whole picture shows under the
/// layer while the layer shows a part and all through a swap, until the new generation's pictures show fully. A still
/// that can't be made leaves the stills standing as they were. Pictures of the session before a visit carried on in
/// cover only until the new session's first picture shows fully. As another display shows, nothing covers it and the
/// layer hides until that display's first picture: no picture of the display before shows over it.
package struct StillCover<Still> {
  /// How much the layer the pictures are drawn in shows.
  package enum Live: Equatable {
    /// Hidden behind the stills, waiting for the new generation's first picture.
    case hidden
    /// Fading in over the stills.
    case fading
    /// Showing fully.
    case shown
  }

  /// The still of a part of the display shown before the new generation, and that part.
  package private(set) var before: (still: Still, region: Region)?
  /// The last picture of the whole display.
  package private(set) var whole: Still?
  // How finely the pictures the still before and the whole picture are of were encoded.
  private var qp: (before: UInt8, whole: UInt8) = (.zero, .zero)
  /// The part the pictures drawn now show, as last placed; nil for all of it.
  package private(set) var region: Region?
  /// How much the layer shows.
  package private(set) var live = Live.shown
  /// Counts each still stood, so a fade's end that a newer still overtook leaves that one.
  package private(set) var stood = 0
  /// Whether the stills are of the session before the visit carried on, and go once the new session's first picture
  /// shows fully.
  package private(set) var carried = false

  /// Creates the cover with no still kept and the live picture shown.
  package init() {}

  /// Whether the last picture of the whole display shows, under the layer: while the layer shows a part, and until
  /// the layer shows fully after a swap.
  package var showsWhole: Bool {
    whole != nil && (region != nil || live != .shown)
  }

  /// Whether a still of a picture that never showed is taken, one that waited behind the stills for the part asked
  /// after it: of all of the display, where there is none of this session to lie under its parts.
  ///
  /// - Parameter region: The part of the display it shows; nil for all of it.
  /// - Returns: Whether it is.
  package func takesHidden(_ region: Region?) -> Bool {
    region == nil && (whole == nil || carried)
  }

  /// A new generation started: the still of the picture before stands where it showed, a still of the whole display
  /// as the whole picture, and the layer hides behind the stills until the new generation's first picture is drawn.
  ///
  /// - Parameters:
  ///   - still: The still of the picture before; nil where none could be made, which leaves the stills as they are, as
  ///     one that never showed does where it isn't taken.
  ///   - region: The part of the display it shows; nil for all of it.
  ///   - qp: How finely the picture it is of was encoded.
  ///   - showed: Whether that picture showed. One that didn't only becomes the whole picture, where it is taken
  ///     (``takesHidden(_:)``).
  ///   - isNew: Whether it is known to be of the session under way, so a whole picture outlasts that session's first.
  package mutating func stand(
    _ still: Still?,
    region: Region?,
    qp: UInt8 = .zero,
    showed: Bool = true,
    isNew: Bool = false
  ) {
    stood &+= 1
    live = .hidden
    guard let still, showed || takesHidden(region) else {
      return
    }
    if region == nil, isNew {
      carried = false
    }
    if let region {
      before = (still, region)
      self.qp.before = qp
    } else {
      // Newer than any part standing, and covering all of it.
      whole = still
      before = showed ? nil : before
      self.qp.whole = qp
    }
  }

  /// What stands for the picture before as a new generation showing `part` judges it (``StillSwap``): the still before
  /// where one stands, else the whole picture; nil where neither does.
  ///
  /// - Parameters:
  ///   - part: The part the new generation shows; nil for all of the display.
  ///   - pixels: A still's pixels across.
  ///   - spans: How many of the screen's pixels across a part of the display spans at the zoom the view rests at.
  /// - Returns: What stands.
  package func standing(
    over part: Region?,
    pixels: (Still) -> CGFloat,
    spans: (Region?) -> CGFloat
  ) -> StillSwap.Standing? {
    if let before {
      return StillSwap.Standing(
        pixels: pixels(before.still),
        region: before.region,
        qp: qp.before,
        over: part,
        spans: spans
      )
    }
    return whole.map { whole in
      StillSwap.Standing(pixels: pixels(whole), region: nil, qp: qp.whole, over: part, spans: spans)
    }
  }

  /// The pictures drawn now show `region`.
  ///
  /// - Parameter region: The part; nil for all of the display.
  package mutating func place(_ region: Region?) {
    self.region = region
  }

  /// The new generation's first picture is drawn: the layer fades in over the stills.
  ///
  /// - Returns: The still stood that the fade is for, which ``faded(_:)`` is given as it ends.
  package mutating func firstDrawn() -> Int {
    live = .fading
    return stood
  }

  /// A fade in ended: unless a newer still overtook it, the layer shows fully, the still before goes, and so does the
  /// whole picture of a session before.
  ///
  /// - Parameter stand: The still stood that the fade was for.
  package mutating func faded(_ stand: Int) {
    guard stand == stood else {
      return
    }
    live = .shown
    before = nil
    if carried {
      whole = nil
      carried = false
    }
  }

  /// The visit carries on in a new session: the stills standing stand until its first picture shows fully, then go.
  package mutating func carryOn() {
    carried = whole != nil || before != nil
  }

  /// Lets go of every still, as a message stands in the picture's place or goes: what it was of may be long over, or
  /// from before the Mac was locked.
  package mutating func drop() {
    before = nil
    whole = nil
    carried = false
  }

  /// Lets go of every still, as another display shows, and the layer hides until the next generation's first picture
  /// is drawn: what it holds until then is of the display before.
  package mutating func blank() {
    forget()
    live = .hidden
  }

  /// Lets go of every still, as their display or visit goes, and the layer shows.
  package mutating func forget() {
    stood &+= 1
    drop()
    live = .shown
  }
}
