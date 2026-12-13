import SwiftUI

/// The room the Mac's picture has, with what stands at its foot: the keys row, the strip of typed text over it, and
/// Echo's own keyboard under them. The strip stands over the picture and takes none of its room. At Fit
/// the picture's room ends ``gap`` above the row, so the picture fits and centres above the row with nothing of it
/// covered or cut, whatever the display's shape, and has the whole room again once the row goes. A keyboard takes none
/// of the room: it comes and goes with every field, and each new fit starts the Mac's picture afresh, so the picture
/// keeps the fit it has and rises clear of the keyboard instead. At 100% the picture has the whole
/// room and scrolls clear of what stands at its foot. Pure.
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

  /// Creates the room.
  ///
  /// - Parameters:
  ///   - whole: The whole room, as the window measures it.
  ///   - row: The keys row's height, as it lays out; nil while it is hidden.
  ///   - keyboard: How far up from the room's foot Echo's own keyboard reaches; zero while none is up.
  ///   - strip: How much the strip of typed text over the row takes, with its gap; zero while it doesn't show.
  ///   - rail: Which side of the room the rail stands beside it on; nil for none.
  public init(
    whole: CGSize,
    row: CGFloat? = nil,
    keyboard: CGFloat = 0,
    strip: CGFloat = 0,
    rail: StageStand.Side? = nil
  ) {
    self.whole = whole
    self.row = row
    self.keyboard = keyboard
    self.strip = strip
    self.rail = rail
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
  /// the strip's over it, while they stand on the keyboard. It is what the card's lift reckons with; nil while no
  /// keyboard is up, as the row alone covers nothing of the picture.
  public var cover: CGFloat? {
    guard keyboard > .zero else {
      return nil
    }
    return max(.zero, whole.height - keyboard - (row ?? .zero) - strip)
  }

  /// How far up from the whole room's foot the keyboard, the row and the strip reach, which the picture scrolls clear
  /// of at 100%.
  public var foot: CGFloat {
    keyboard + (row ?? .zero) + strip
  }
}
