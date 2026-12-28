import SwiftUI

extension KeyRowLayout {
  /// Where a pressed key's callout stands across the row over its key: centred over it, or, near an end of the row,
  /// lined up with the key's outer side, so it stays on the screen.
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

  /// The least room the panel of the Mac's commands is held to under a fold: its title and a row of commands. Not
  /// measured.
  static let leastPanel: CGFloat = 120

  /// The room the panel of the Mac's commands has over the row: what is over the crease where it stands clear of a fold
  /// right over the row, or what is under the fold where the row stands far enough under one, so it scrolls there
  /// rather than cross the fold; all the room where that is too little for a row of commands under its title.
  ///
  /// - Parameters:
  ///   - room: The room over the row and the strip, up to the top of the row's room.
  ///   - under: What of it is under a fold across the room; without end with none.
  ///   - crease: How far the panel rises to clear a fold right over the row; zero for not at all.
  /// - Returns: The room.
  static func panelRoom(_ room: CGFloat, underFold under: CGFloat, crease: CGFloat) -> CGFloat {
    guard crease == .zero, under >= leastPanel else {
      return room - crease
    }
    return min(room, under)
  }

  /// Where the arrows' dial stands while a finger holds their joystick, kept inside the row's room (``room``): centred
  /// over the key, but inside the row's ends, at its full size where the room above holds it; smaller where the room
  /// above holds less, down to ``dialLeastScale`` of the key; and where not even that fits, as on a phone in landscape
  /// with the keyboard up, beside the key toward the row's middle, its foot level with the key's, still clear of the
  /// thumb, as large as the room beside holds and never smaller than the key. On a rail it always stands beside the
  /// key, level with its middle, over the picture, as the keys of its card stand over and under it.
  ///
  /// - Parameters:
  ///   - key: The joystick's frame in the row.
  ///   - row: The row's width.
  ///   - above: The room between the key's top and the top of the row's room.
  ///   - crease: How far over the key a fold it stands right under reaches, which the dial stands clear of.
  ///   - onRail: Whether the joystick stands on a rail beside a sideways picture (``StageRail``).
  /// - Returns: Where the dial stands, and its side.
  static func dialPlace(
    over key: CGRect,
    row: CGFloat,
    above: CGFloat,
    crease: CGFloat = .zero,
    onRail: Bool = false
  ) -> DialPlace {
    let full = key.height * dialScale
    let toLeading = key.midX > row / 2
    let beside = toLeading ? key.minX - dialLift : key.maxX + dialLift
    guard !onRail else {
      let point = CGPoint(x: beside, y: key.midY)
      return DialPlace(side: full, alignment: toLeading ? .trailing : .leading, point: point)
    }
    let least = key.height * dialLeastScale
    let over = above - crease - dialLift - dialMargin
    if over >= least {
      let side = min(full, over)
      let inside = side / 2 + dialMargin
      return DialPlace(
        side: side,
        alignment: .bottom,
        point: CGPoint(x: max(inside, min(key.midX, row - inside)), y: key.minY - crease - dialLift)
      )
    }
    return DialPlace(
      side: min(full, max(key.height, above + key.height - dialMargin)),
      alignment: toLeading ? .bottomTrailing : .bottomLeading,
      point: CGPoint(x: beside, y: key.maxY)
    )
  }
}
