import SwiftUI

/// The room the Mac's picture has, with what stands at its foot: the keys row, the strip of typed text over it, and
/// Echo's own keyboard under them. The strip takes none of the picture's room, so it never fits the picture afresh:
/// where the room has the height, the block makes way for it, the picture ``gap`` above the strip as above the row, the
/// same with no row under the strip, and where it hasn't, the strip stands over the picture's foot, which the lift
/// reckons with. At Fit the picture's room ends ``gap`` above the row, so the picture fits and centres above the row
/// with nothing of it covered or cut, whatever the display's shape, and has the whole room again once the row goes. A
/// keyboard takes none of the room: it comes and goes with every field, and each new fit starts the Mac's picture
/// afresh, so the picture keeps the fit it has and rises clear of the keyboard instead. At 100% the picture has the
/// whole room and scrolls clear of what stands at its foot. At Fit the picture stands at the room's top only where a
/// deck stands under it (``DeckRule``), a keyboard is up, or a rail stands beside it; anywhere else it and the row
/// under it are one block, centred in the room. Pure.
public struct PictureRoom: Equatable, Sendable {
  /// Between the picture's card and the keys row under it: the card's inset from the window's edges, so the card
  /// stands as clear of the row as of them.
  public static let gap = WindowChrome.cardInset

  /// The whole room, as the window measures it.
  public var whole: CGSize
  /// The keys row's height, as it lays out; nil while it is hidden.
  public var row: CGFloat?
  /// How far up from the room's foot Echo's own keyboard reaches; zero while none is up.
  public var keyboard: CGFloat
  /// How much the strip of typed text over the row takes, with its gap; zero while it doesn't show.
  public var strip: CGFloat
  /// Which side of the room the rail stands beside it on, where the picture stands at the page's whole height beside
  /// one (``StageStand``); nil while the bar and the row stand over and under it. Beside the rail, Trackpad mode's pad
  /// is the picture itself.
  public var rail: StageStand.Side?
  /// Whether the room draws a deck under the picture where it has room for one: the trackpad while the person
  /// controls in Trackpad mode.
  public var deck: Bool

  /// Creates the room.
  ///
  /// - Parameters:
  ///   - whole: The whole room, as the window measures it.
  ///   - row: The keys row's height, as it lays out; nil while it is hidden.
  ///   - keyboard: How far up from the room's foot Echo's own keyboard reaches; zero while none is up.
  ///   - strip: How much the strip of typed text over the row takes, with its gap; zero while it doesn't show.
  ///   - rail: Which side of the room the rail stands beside it on; nil for none.
  ///   - deck: Whether the room draws a deck under the picture where it has room for one.
  public init(
    whole: CGSize,
    row: CGFloat? = nil,
    keyboard: CGFloat = 0,
    strip: CGFloat = 0,
    rail: StageStand.Side? = nil,
    deck: Bool = false
  ) {
    self.whole = whole
    self.row = row
    self.keyboard = keyboard
    self.strip = strip
    self.rail = rail
    self.deck = deck
  }

  /// The room the picture fits in at Fit: the whole room, or while the keys row shows, down to ``gap`` above where the
  /// row rests at the room's foot.
  public var fitting: CGSize {
    guard let row else {
      return whole
    }
    return CGSize(width: whole.width, height: max(.zero, whole.height - row - Self.gap))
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
  /// stand ``gap`` under the picture itself. Zero where the picture stands at the top, where the strip leaves the block
  /// no room to rise, and while neither shows.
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
    let taken = fits ? row.map { $0 + Self.gap } ?? .zero : .zero
    room.whole = CGSize(width: size.width, height: size.height + taken)
    return room
  }

  // Where a block of a picture `height` tall and what stands under it starts, centred in the room above what a
  // keyboard takes: the row a gap under the picture with the strip over the row, or the strip alone a gap under it.
  // Where the strip leaves no margin, at the room's top, the strip over the picture's foot; nil where the picture and
  // the row alone are taller than that room.
  private func blockTop(height: CGFloat) -> CGFloat? {
    let block = height + (row.map { $0 + Self.gap } ?? .zero)
    let above = whole.height - keyboard
    guard block <= above else {
      return nil
    }
    let strip = strip > .zero ? strip + (row == nil ? Self.gap : .zero) : .zero
    let margin = max(.zero, (above - block - strip) / 2)
    return margin.rounded()
  }
}
