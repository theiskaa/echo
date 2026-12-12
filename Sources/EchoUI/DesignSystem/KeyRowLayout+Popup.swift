import SwiftUI

extension KeyRowLayout {
  /// Where a pressed key's callout, or the arrows' dial, stands above its key: centred over it, or, near an end of the
  /// row, lined up with the key's outer side, so it stays on the screen.
  ///
  /// - Parameters:
  ///   - key: The key's frame in the row.
  ///   - row: The row's width.
  /// - Returns: The side of the popup that is placed, and where across the row it goes.
  static func popupStand(over key: CGRect, row: CGFloat) -> (alignment: Alignment, x: CGFloat) {
    let share = key.midX / max(row, 1)
    if share < popupCentred.lowerBound {
      return (.bottomLeading, key.minX)
    }
    if share > popupCentred.upperBound {
      return (.bottomTrailing, key.maxX)
    }
    return (.bottom, key.midX)
  }
}
