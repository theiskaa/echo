import SwiftUI

extension KeyRowLayout {
  /// Where a pressed key's callout, or the arrows' dial, stands across the row over its key: centred over it, or, near
  /// an end of the row, lined up with the key's outer side, so it stays on the screen.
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

  /// Where the arrows' dial stands while a finger holds their joystick, kept inside the row's room (``room``): over the
  /// key at its full size where the room above holds it; smaller where the room above holds less, down to
  /// ``dialLeastScale`` of the key; and where not even that fits, as on a phone in landscape with the keyboard up,
  /// beside the key toward the row's middle, its foot level with the key's, still clear of the thumb, as large as the
  /// room beside holds and never smaller than the key.
  ///
  /// - Parameters:
  ///   - key: The joystick's frame in the row.
  ///   - row: The row's width.
  ///   - above: The room between the key's top and the top of the row's room.
  /// - Returns: Where the dial stands, and its side.
  static func dialPlace(over key: CGRect, row: CGFloat, above: CGFloat) -> DialPlace {
    let full = key.height * dialScale
    let least = key.height * dialLeastScale
    let over = above - dialLift - dialMargin
    if over >= least {
      let stand = popupStand(over: key, row: row)
      return DialPlace(
        side: min(full, over),
        alignment: stand.alignment,
        point: CGPoint(x: stand.x, y: key.minY - dialLift)
      )
    }
    let side = min(full, max(key.height, above + key.height - dialMargin))
    let toLeading = key.midX > row / 2
    return DialPlace(
      side: side,
      alignment: toLeading ? .bottomTrailing : .bottomLeading,
      point: CGPoint(x: toLeading ? key.minX - dialLift : key.maxX + dialLift, y: key.maxY)
    )
  }
}
