import SwiftUI

/// What a finger on a key did (``KeyRowPressing``): its points the window's as the feed hears them, the row's room's
/// (``KeyRowLayout/rowSpace``) as the key is told them.
enum KeyRowPressChange: Equatable {
  /// It landed, or slid back on, here.
  case landed(CGPoint)
  /// It moved, to here, this far from where it landed.
  case moved(CGPoint, CGSize)
  /// It lifted.
  case lifted
  /// The system took the finger, as for the swipe home, the key stopped taking touches, or the finger slid off a key
  /// that takes its press back.
  case taken
}
