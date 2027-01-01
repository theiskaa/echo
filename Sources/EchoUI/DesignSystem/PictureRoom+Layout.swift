import SwiftUI

extension PictureRoom {
  /// Between the picture's card and the keys row under it: the card's inset from the window's edges, so the card
  /// stands as clear of the row as of them.
  public static let gap = WindowChrome.cardInset

  /// The room the picture's card has: the whole room, or while the keys row shows, down to ``gap`` above where the row
  /// rests at the room's foot. The picture fits in all of it at Fit and has all of it past Fit, but above a fold, where
  /// it has ``screen``.
  public var fitting: CGSize {
    CGSize(width: whole.width, height: max(.zero, whole.height - rowTaken))
  }

  /// What the keys row takes of the picture's room, its height with no keyboard up and ``gap`` over it; none while it
  /// is hidden, none beside the rail, where it comes and goes with a keyboard, which takes none of the room, and none
  /// where a fold gives the picture the half above it, which the row is never in.
  public var rowTaken: CGFloat {
    guard rail == nil, halves == nil else {
      return .zero
    }
    return row.map { max($0, rowAtRest) + Self.gap } ?? .zero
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

  /// The room as it is with no keyboard up and no strip.
  public var uncovered: PictureRoom {
    var room = self
    room.keyboard = .zero
    room.strip = .zero
    return room
  }

  /// The part of a pad its corner stands at the foot of: beside the rail, where the picture is the pad and the strip of
  /// typed text covers nearly all of the picture's foot, what the strip leaves over it, so the corner shows whole and
  /// its tap is where it shows. Under the bar the strip is no wider than the keys, clear of the corner; and a keyboard
  /// covers the corner and what is under it alike, and leaves it where it is.
  ///
  /// - Parameter pad: The pad, in the room.
  /// - Returns: The part.
  public func overStrip(_ pad: CGRect) -> CGRect {
    guard rail != nil, let cover, strip > .zero, keyboard == .zero, cover < pad.maxY else {
      return pad
    }
    return CGRect(x: pad.minX, y: pad.minY, width: pad.width, height: max(.zero, cover - pad.minY))
  }

  /// How far up from the whole room's foot the keyboard, the row and the strip reach: not at all while the row stands
  /// under a fold.
  public var foot: CGFloat {
    rowTop == nil ? keyboard + (row ?? .zero) + strip : .zero
  }

  /// Whether the picture stands at the top of the room it fits in at Fit, rather than with the keys row under it as
  /// one block, centred in the room above what a keyboard takes: where the room has place for a deck under it, drawn or
  /// not, so the pad has the room under the thumb, what the keys open has it in Touch mode, and a switch between them
  /// moves nothing; beside the rail, which it stands level with; above a fold, on the screen's half; and where
  /// the block has no room above a keyboard, so the picture rises clear of it as before.
  ///
  /// - Parameter display: The display's size, in any unit: only its shape counts.
  /// - Returns: Whether it does.
  public func standsAtTop(display: CGSize) -> Bool {
    guard rail == nil, halves == nil else {
      return true
    }
    guard deckAtFit(display: display) == nil else {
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
    return deckAtFit(display: display) != nil
  }

  /// The deck the room has place for under the picture at Fit, whether or not it draws one, with nothing covering the
  /// room's foot.
  ///
  /// - Parameter display: The display's size, in any unit: only its shape counts.
  /// - Returns: The deck's frame; nil where there is no place for one.
  public func deckAtFit(display: CGSize) -> CGRect? {
    let top = PictureFit.frame(display: display, in: screen, top: true)
    return DeckRule.frame(in: fitting, picture: top, halves: halves)
  }

  /// The picture's frame at Fit: at the top of ``fitting`` as ``standsAtTop(display:)`` says, else the top of the block
  /// it and the row under it make, centred in the room above what a keyboard takes. Across, it is centred in the room,
  /// or past a fold down through it where all of it has room there (``pastFold(_:)``). Where the picture fills the room
  /// (``fills``), the least that covers all of it instead.
  ///
  /// - Parameter display: The display's size, in any unit: only its shape counts.
  /// - Returns: The frame, in whole points; all of ``screen`` before the display's shape is known.
  public func fitted(display: CGSize) -> CGRect {
    guard !fills else {
      return PictureFit.cover(display: display, in: screen)
    }
    var frame = pastFold(PictureFit.frame(display: display, in: screen, top: true))
    guard !standsAtTop(display: display), let top = blockTop(height: frame.height) else {
      return frame
    }
    frame.origin.y = top
    return frame
  }

  /// How far the keys row rises at Fit from where it rests, at the room's foot or on a keyboard, to stand ``gap``
  /// under a picture centred with it, with the strip over it between the two; with no row, how far the strip rises to
  /// stand ``gap`` under the picture itself. Where the row stands under a fold, how far that is from the room's foot.
  /// Zero elsewhere where the picture stands at the top, where the margin under the picture has no room for the strip,
  /// and while neither shows.
  ///
  /// - Parameter display: The display's size, in any unit: only its shape counts.
  /// - Returns: How far, in points.
  public func rowRise(display: CGSize) -> CGFloat {
    if let rowTop {
      return whole.height - rowTop - (row ?? .zero)
    }
    guard row != nil || strip > .zero, !standsAtTop(display: display) else {
      return .zero
    }
    let under = (row ?? .zero) + Self.gap + strip
    return max(.zero, whole.height - keyboard - under - fitted(display: display).maxY)
  }

  /// Where the keys row's place starts, as a height in the room: as high as it rises at Fit (``rowRise(display:)``),
  /// and at the room's foot or on a keyboard past Fit, but under a fold, where it stays at every zoom.
  ///
  /// - Parameters:
  ///   - display: The display's size, in any unit: only its shape counts.
  ///   - rests: Whether the picture rests at Fit.
  /// - Returns: The height.
  public func rowStand(display: CGSize, rests: Bool) -> CGFloat {
    let rise = rests || rowTop != nil ? rowRise(display: display) : .zero
    return whole.height - keyboard - rise - (row ?? .zero)
  }

  /// The room as a picture's card of `size` has it: the card's own, above the row.
  ///
  /// - Parameter size: The card's room.
  /// - Returns: The room, as the card's size says it is now.
  public func card(_ size: CGSize) -> PictureRoom {
    var room = self
    room.whole = CGSize(width: size.width, height: size.height + rowTaken)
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
