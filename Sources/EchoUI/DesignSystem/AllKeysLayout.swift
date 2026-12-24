import SwiftUI

/// The sizes of the list of every key (``AllKeysList``).
enum AllKeysLayout {
  /// The popover's width at the default text size, on an iPad: four keys across.
  static let width: CGFloat = 360
  /// The popover's height at the default text size.
  static let height: CGFloat = 560
  /// A key's cap: the keys row's height, and wider than tall, as a keyboard's keys that hold a word.
  static let cap = CGSize(width: 52, height: 44)
  /// The cap's corner.
  static let capCorner: CGFloat = 12
  /// The room a word on a cap keeps from the cap's sides, both together.
  static let wordInset: CGFloat = 8
  /// Between a cap and its name under it.
  static let nameGap: CGFloat = 5
  /// The least a key takes across, at the default text size: a cap and a name as "Screenshot" under it. Four stand
  /// across from 304 pt, under the 323 pt an iPhone 375 pt wide leaves a group's keys.
  static let columnLeast: CGFloat = 76
  /// Between two lines of keys.
  static let lineGap: CGFloat = 10
  /// Between a group's edge and its keys.
  static let groupInset: CGFloat = 14
  /// Between the sheet's edge and its groups.
  static let edge: CGFloat = 12
  /// Between a group's title and its keys.
  static let titleGap: CGFloat = 6
  /// How far a group's title stands in from its group's edge.
  static let titleInset: CGFloat = 16
  /// Between two groups.
  static let groupGap: CGFloat = 20
}
