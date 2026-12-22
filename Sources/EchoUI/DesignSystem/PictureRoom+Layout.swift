import SwiftUI

extension PictureRoom {
  /// Between the picture's card and the keys row under it: the card's inset from the window's edges, so the card
  /// stands as clear of the row as of them.
  public static let gap = WindowChrome.cardInset

  /// The room the picture fits in at Fit: the whole room, or while the keys row shows, down to ``gap`` above where the
  /// row rests at the room's foot.
  public var fitting: CGSize {
    CGSize(width: whole.width, height: max(.zero, whole.height - rowTaken))
  }

  /// What the keys row takes of the picture's room at Fit, its height with no keyboard up and ``gap`` over it; none
  /// while it is hidden.
  public var rowTaken: CGFloat {
    row.map { max($0, rowAtRest) + Self.gap } ?? .zero
  }

  /// The top of what the fitting room can't make way for, as a height in the room: the keyboard's, or the row's, and
  /// the strip's over it, where they rest, on the keyboard or at the room's foot. It is what the card's lift and the
  /// trackpad under the picture reckon with; nil while no keyboard is up and no strip shows, as the row alone covers
  /// nothing of the picture.
  public var cover: CGFloat? {
    guard keyboard > .zero || strip > .zero else {
      return nil
    }
    return max(.zero, whole.height - keyboard - (row ?? .zero) - strip)
  }

  /// How far up from the whole room's foot the keyboard, the row and the strip reach, which the picture scrolls clear
  /// of at 100%.
  public var foot: CGFloat {
    keyboard + (row ?? .zero) + strip
  }

  /// Whether the picture stands at the top of the room it fits in at Fit, rather than with the keys row under it as
  /// one block, centred in the room above what a keyboard takes: where a deck stands under it, so the pad has the
  /// room under the thumb; beside the rail, which it stands level with; and where the block has no room above a
  /// keyboard, so the picture rises clear of it as before.
  ///
  /// - Parameter display: The display's size, in any unit: only its shape counts.
  /// - Returns: Whether it does.
  public func standsAtTop(display: CGSize) -> Bool {
    guard rail == nil else {
      return true
    }
    guard !hasDeck(display: display) else {
      return true
    }
    return blockTop(height: PictureFit.frame(display: display, in: fitting, top: true).height) == nil
  }

  /// Whether a deck stands under the picture at Fit: where the room draws one and has room for it under the picture
  /// standing at its top (``DeckRule``), and never beside the rail, where the picture is the pad. It goes by the way to
  /// point and the room's shape alone, so watching, controlling and a reconnect all lay the room out alike.
  ///
  /// - Parameter display: The display's size, in any unit: only its shape counts.
  /// - Returns: Whether one does.
  public func hasDeck(display: CGSize) -> Bool {
    guard deck, rail == nil else {
      return false
    }
    let top = PictureFit.frame(display: display, in: fitting, top: true)
    return DeckRule.frame(in: fitting, picture: top) != nil
  }

  /// The picture's frame at Fit: at the top of ``fitting`` as ``standsAtTop(display:)`` says, else the top of the block
  /// it and the row under it make, centred in the room above what a keyboard takes.
  ///
  /// - Parameter display: The display's size, in any unit: only its shape counts.
  /// - Returns: The frame, in whole points; the whole fitting room before the display's shape is known.
  public func fitted(display: CGSize) -> CGRect {
    var frame = PictureFit.frame(display: display, in: fitting, top: true)
    guard !standsAtTop(display: display), let top = blockTop(height: frame.height) else {
      return frame
    }
    frame.origin.y = top
    return frame
  }

  /// How far the keys row rises at Fit from where it rests, at the room's foot or on a keyboard, to stand ``gap``
  /// under a picture centred with it, with the strip over it between the two; with no row, how far the strip rises to
  /// stand ``gap`` under the picture itself. Zero where the picture stands at the top, where the margin under the
  /// picture has no room for the strip, and while neither shows.
  ///
  /// - Parameter display: The display's size, in any unit: only its shape counts.
  /// - Returns: How far, in points.
  public func rowRise(display: CGSize) -> CGFloat {
    guard row != nil || strip > .zero, !standsAtTop(display: display) else {
      return .zero
    }
    let under = (row ?? .zero) + Self.gap + strip
    return max(.zero, whole.height - keyboard - under - fitted(display: display).maxY)
  }

  /// The room as a picture's card of `size` has it: the room above the row where the picture fits, else the whole.
  ///
  /// - Parameters:
  ///   - size: The card's room.
  ///   - fits: Whether the picture fits its room, which then ends above the row.
  /// - Returns: The room, as the card's size says it is now.
  public func card(_ size: CGSize, fits: Bool) -> PictureRoom {
    var room = self
    room.whole = CGSize(width: size.width, height: size.height + (fits ? rowTaken : .zero))
    return room
  }

  // Where a block of a picture `height` tall and the row a gap under it starts, centred in the room above what a
  // keyboard takes; nil where the two are taller than that room. The strip moves nothing of it: it takes the margin
  // under the picture, the row going down by as much, and where the margin is short, the picture's foot.
  private func blockTop(height: CGFloat) -> CGFloat? {
    let block = height + (row.map { $0 + Self.gap } ?? .zero)
    let above = whole.height - keyboard
    guard block <= above else {
      return nil
    }
    let margin = (above - block) / 2
    return margin.rounded()
  }
}
