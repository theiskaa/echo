import SwiftUI

/// How the windows on the card of the Mac's windows share its lines (``WindowCardLayout``): how many of a width fit on
/// one, how wide each is then, and how tall its name stands under its picture. Pure.
struct WindowCardGrid: Equatable {
  // Across at any width where two are no narrower than a name needs at the person's text size, as they are between full
  // screen's sides at a phone's largest sizes, and the least width of a window where the card has room for more.
  private static let leastOfTwo: CGFloat = 90
  private static let leastOfMany: CGFloat = 190
  // The least width of a window on a card along a picture's foot or low under one, at the text's usual size: four to a
  // line on a 17 Pro sideways, three on an SE and on an upright folded Duo. Chosen by eye.
  private static let leastNarrow: CGFloat = 130
  /// The fewest to a line, but where a name would have too little room.
  static let leastColumns = 2

  /// The card's width between its sides.
  let inside: CGFloat
  /// An app's icon's height under a picture, as scaled, which its window's name has too.
  let icon: CGFloat
  /// How much larger than usual the person's text is.
  let grown: CGFloat

  /// How many pictures stand on a line at their usual width.
  var wide: Int {
    max(columns(Self.leastOfMany), few)
  }

  /// How many stand on one where the card lies low.
  var narrow: Int {
    max(columns(Self.leastNarrow * grown), few)
  }

  private var few: Int {
    min(max(columns(Self.leastOfTwo * grown), 1), Self.leastColumns)
  }

  /// How many fit on a line.
  ///
  /// - Parameter least: The least width of one.
  /// - Returns: How many; zero where not even one does.
  func columns(_ least: CGFloat) -> Int {
    Int((inside + WindowCardLayout.gap) / (least + WindowCardLayout.gap))
  }

  /// How wide each of so many on a line is.
  ///
  /// - Parameter count: How many.
  /// - Returns: The width.
  func share(_ count: Int) -> CGFloat {
    (inside - WindowCardLayout.gap * CGFloat(count - 1)) / CGFloat(count)
  }

  /// How tall the name under a picture stands with the gap over it.
  ///
  /// - Parameters:
  ///   - count: How many stand on a line.
  ///   - wraps: Whether a name may take a second line, as it does where they are narrow.
  /// - Returns: The height.
  func caption(_ count: Int, wraps: Bool) -> CGFloat {
    let second = wraps && share(count) < WindowCardLayout.nameWraps * grown
    return WindowCardLayout.captionGap + icon
      + (second ? WindowCardLayout.secondLine * icon / WindowCardLayout.icon : .zero)
  }
}
