import SwiftUI

/// The corner of a Mac's screen the introduction draws on iOS (``DrawnMenu``), in that Mac's own points: a stretch of
/// it this tall, as wide as the picture's shape takes, drawn at the size the picture has.
enum DrawnMenuLayout {
  static let height: CGFloat = 208
  /// How much of the screen shows across, from the least, where the picture is as tall as it gets, to the most, where
  /// it leaves room for the steps under it: on iPhone Duo's cover the whole page still fits with it.
  static let across: ClosedRange<CGFloat> = 354...520
  /// The menu bar, and what stands in it from its trailing end: the clock's place, then each item.
  static let bar: CGFloat = 30
  static let barInset: CGFloat = 12
  static let itemGap: CGFloat = 19
  static let clock = CGSize(width: 64, height: 7)
  static let item = Font.system(size: 14, weight: .medium)
  /// What is lit behind Echo's mark while its menu is open, past the mark on each side, and its corner.
  static let litInset: CGFloat = 6
  static let litHeight: CGFloat = 26
  static let litCorner: CGFloat = 6
  /// The menu's words.
  static let title = Font.system(size: 13, weight: .semibold)
  static let row = Font.system(size: 13)
  static let shadow: CGFloat = 16
  static let shadowDrop: CGFloat = 8
  /// A Mac's switch and its knob.
  static let track = CGSize(width: 44, height: 20)
  static let knob = CGSize(width: 26, height: 16)

  /// The heights a picture this wide may have.
  ///
  /// - Parameter width: The picture's width.
  /// - Returns: From the least to the most.
  static func heights(in width: CGFloat) -> ClosedRange<CGFloat> {
    width * height / across.upperBound...width * height / across.lowerBound
  }
}
