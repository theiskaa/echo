import SwiftUI

/// Where the card of the Mac's windows stands over the pad under an upright picture, and how its pictures stand there
/// (``WindowCardLayout``). It keeps to the pad, clear of the picture, where more than half as many pictures show whole
/// there as would higher up: on a folded Duo, but not on an iPhone SE, where it would halve them. Neither the look nor
/// the number of windows counts, so changing them never moves the card over the picture. Where the pad is too low for
/// that, the pictures stand narrower and flatter if more then fit on a line, as they do on a card along a sideways
/// picture's foot. Pure.
struct WindowCardStand: Equatable {
  /// Whether the card keeps to the pad, rather than rising over the picture.
  let keepsToPad: Bool
  /// Whether its pictures stand narrow, more to a line.
  let isNarrow: Bool
  /// Whether a name may take two lines under its picture.
  let wrapsNames: Bool

  /// Decides it.
  ///
  /// - Parameters:
  ///   - grid: How the windows share a line.
  ///   - displays: How many displays stand at the card's foot.
  ///   - key: A key's height, as scaled.
  ///   - pad: How tall the pad is; zero for none.
  ///   - room: The most the card may stand tall.
  ///   - lies: Whether it lies along a sideways picture's foot, where it has no pad.
  init(_ grid: WindowCardGrid, displays: Int, key: CGFloat, pad: CGFloat, room: CGFloat, lies: Bool) {
    guard !lies else {
      keepsToPad = false
      isNarrow = true
      wrapsNames = false
      return
    }
    let (wide, narrow) = (grid.wide, grid.narrow)
    let pills = CGFloat((displays + wide - 1) / wide) * KeyRowFit.key(key)
    // How many pictures of a shape show whole on a card so tall, were there enough to fill it.
    func showing(_ across: Int, of shape: CGFloat, in height: CGFloat, wraps: Bool = true) -> Int {
      let step = grid.share(across) * shape + grid.caption(across, wraps: wraps) + WindowCardLayout.gap
      let left = height - KeyRowLayout.padding * 2 - WindowCardLayout.title(key: key) - pills - WindowCardLayout.ends
      let lines = left / step - WindowCardLayout.peek
      return max(Int(lines.rounded(.down)), .zero) * across
    }
    let shape = WindowCardLayout.shape
    let higher = showing(wide, of: shape, in: room)
    let holdsWide = showing(wide, of: shape, in: pad) * 2 > higher
    let flatter =
      narrow > wide ? showing(narrow, of: WindowCardLayout.shapes.lowerBound, in: pad, wraps: false) : .zero
    isNarrow = !holdsWide && flatter * 2 > higher
    keepsToPad = holdsWide || isNarrow
    wrapsNames = !isNarrow || showing(narrow, of: shape, in: pad) > .zero
  }
}
