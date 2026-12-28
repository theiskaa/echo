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
  static let nameGap: CGFloat = 4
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
  /// What the system keeps clear between a popover and the sides of the half it stands in, both together, and a little
  /// over. Not measured.
  static let popoverClear: CGFloat = 40

  /// The most the popover takes with a fold through the page, as the system stands one on one side of it only where it
  /// fits there, and over its own key where it is taller than the room beside that: across, what one side of a fold
  /// down the page holds; down, what is over the key, or under it where it stands under a fold across the page.
  ///
  /// - Parameters:
  ///   - key: All Keys' frame in the page.
  ///   - page: The page's size.
  ///   - divisions: The places the display reserves where it divides, with their margins, in the page's space.
  /// - Returns: The size; without end with no fold.
  static func most(over key: CGRect, in page: CGSize, clear divisions: [CGRect]) -> CGSize {
    let endless = CGFloat.infinity
    if let down = KeyRowParting.fold(divisions, width: page.width) {
      return CGSize(width: max(down.lowerBound - popoverClear, width), height: key.minY - popoverClear)
    }
    if let across = PictureRoom.fold(divisions, height: page.height) {
      let beside = key.minY >= across.upperBound ? page.height - key.maxY : key.minY
      return CGSize(width: endless, height: beside - popoverClear)
    }
    return CGSize(width: endless, height: endless)
  }
}
