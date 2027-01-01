import CoreGraphics
import EchoModel
import EchoWire

/// What the shared Mac is asked for before the part that shows: all of its display, once, as large as it is at Fit.
/// That picture then lies under every part after it (``StillCover``), so a pinch out, a long pan or leaving full screen
/// shows a moment-old picture where the Mac hasn't sent the new one yet, never an empty edge. A visit that opens at Fit
/// has it already; one that opens zoomed or in full screen asks for it first, and for its part as soon as the picture
/// is drawn. It is asked for again in each session, for each display and each size of one, and once the picture comes
/// after a message stood in its place, as while that Mac was locked, from the visit's start or later: nothing from
/// before then lies under it. Where pictures of all of the display draw anyway then, that counts, as the Mac may go on
/// with the same ones, whose first is never told again. Pure.
package struct WholeFirst: Equatable {
  /// Whether a picture of all of the display was drawn, so a part may be asked for.
  package private(set) var isDrawn = false
  /// Whether a message stands in the picture's place, when nothing drawn counts.
  package private(set) var isHidden = false

  /// Creates the rule before anything was drawn.
  package init() {}

  /// A new session, another display or a new size of it: nothing drawn so far is of it.
  ///
  /// - Parameter drawsWhole: Whether pictures of all of it go on being drawn all the same; not unless said.
  package mutating func startOver(drawsWhole: Bool = false) {
    isDrawn = drawsWhole && !isHidden
  }

  /// A picture of `region` was drawn.
  ///
  /// - Parameter region: The part of the display it shows; nil for all of it.
  package mutating func drew(_ region: Region?) {
    if region == nil, !isHidden {
      isDrawn = true
    }
  }

  /// The visit is drawn as `chrome` says: as a message comes in the picture's place, or goes, nothing drawn until now
  /// counts, and every still of it is to be let go.
  ///
  /// - Parameters:
  ///   - chrome: The visit's chrome.
  ///   - drawsWhole: Whether pictures of all of the display are drawn now.
  /// - Returns: Whether a message came or went.
  package mutating func follows(_ chrome: ViewerChromeState, drawsWhole: @autoclosure () -> Bool) -> Bool {
    let hides = !chrome.hasPicture && chrome.message != nil
    guard hides != isHidden else {
      return false
    }
    isHidden = hides
    startOver(drawsWhole: drawsWhole())
    return true
  }

  /// What the Mac is asked for now.
  ///
  /// - Parameters:
  ///   - wanted: What the stage wants of it.
  ///   - fit: The pixels all of the display takes at Fit.
  /// - Returns: It, or all of the display while a picture of that is still to come.
  package func viewport(_ wanted: Viewport, fit: CGSize) -> Viewport {
    guard !isDrawn, wanted.region != nil else {
      return wanted
    }
    return Viewport(display: wanted.display, width: UInt32(fit.width), height: UInt32(fit.height))
  }
}
