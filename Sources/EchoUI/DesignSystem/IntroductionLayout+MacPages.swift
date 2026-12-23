import SwiftUI

/// What stands in the middle of the Mac's introduction pages.
extension IntroductionLayout {
  /// Between the two choices.
  static let choiceGap: CGFloat = 10
  /// The edge of the one chosen, and the tick at a choice's end: filled, or an empty circle.
  static let choiceEdge: CGFloat = 2
  static let choiceTick: CGFloat = 22
  static let choiceTickMark: CGFloat = 11
  static let choiceTickRing: CGFloat = 1.5

  /// The tick before "Allowed" or "Paired" at a row's end, and what is between the two.
  static let doneTick: CGFloat = 12
  static let doneGap: CGFloat = 6
  /// The least a permission's end takes across, as wide as "Allowed" after its tick, so the row's words keep their
  /// lines as what stands there changes.
  static let standing: CGFloat = 72

  /// Over a group of devices: its heading's height, whatever stands beside it, and what is between it and the list.
  static let heading: CGFloat = 16
  static let headingGap = Spacing.s
  /// How much white the accent takes in dark for words that are a button: the system's blue then stands 4.5 to 1 on a
  /// row's capsule, where alone it stands 2.6 to 1 (measured on macOS 27).
  static let linkLight: CGFloat = 0.4
  /// Between two groups, and between the last and what else helps to add a device.
  static let groupGap: CGFloat = 18
  static let waysGap: CGFloat = 14
}
