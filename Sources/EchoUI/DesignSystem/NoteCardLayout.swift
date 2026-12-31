import SwiftUI

/// A visit's note on its card: the card's sizes, and when the pad under an iOS picture holds it. Pure.
enum NoteCardLayout {
  /// The most it spreads: across any iPhone's pad, the widest of which, a folded Duo's, gives it 433 pt, and on an iPad
  /// a card with lines easy to read.
  static let width: CGFloat = 440
  /// Inside it, round its words and its button.
  static let padding = EdgeInsets(top: 12, leading: 14, bottom: 12, trailing: 14)
  /// Between its words and its button.
  static let gap: CGFloat = 10
  /// The largest text it shows, past which one with a button would leave a phone's pad no room for a finger.
  static let largestText = ControlLayout.noteLargestText
  /// The least height of a pad it stands on: a title, two lines and a button, and under them room for a finger.
  static let leastPad: CGFloat = 220
  /// The least height of the ground under the keys row it stands on: a title, two lines, or three in larger text, and
  /// a button, of two lines where larger text breaks the Mac's name in it, as tall as the tallest tip about the keys
  /// measured 359 pt across, an iPhone's narrowest row.
  ///
  /// - Parameter size: The text's size.
  /// - Returns: The height.
  static func leastUnder(at size: DynamicTypeSize) -> CGFloat {
    switch size {
    case ...DynamicTypeSize.large: 136
    case .xLarge: 165
    case .xxLarge: 179
    case .xxxLarge: 206
    default: 234
    }
  }

  /// Whether the visit's notes stand on the pad, rather than over the picture and the keys row: where one shows, tall
  /// enough under what stands there already, and the trackpad's lesson isn't on it.
  ///
  /// - Parameters:
  ///   - pad: The pad as it is drawn; nil while none is.
  ///   - taken: What the pad's other cards take of it.
  ///   - lesson: Whether the trackpad's lesson runs.
  /// - Returns: Whether they do.
  static func onPad(_ pad: CGRect?, taken: CGFloat, lesson: Bool) -> Bool {
    guard let pad, !lesson else {
      return false
    }
    return pad.height - taken >= leastPad
  }
}
