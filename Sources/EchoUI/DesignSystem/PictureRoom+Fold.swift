import SwiftUI

extension PictureRoom {
  /// The fold that runs across a room, as the span it takes of the room's height: the first place the display divides
  /// that lies between the room's top and its foot, as one down the room reaches past both.
  ///
  /// - Parameters:
  ///   - divisions: The places the display reserves where it divides, with their margins, in the room's space.
  ///   - height: The room's height.
  /// - Returns: The span, or nil with no fold across the room.
  public static func fold(_ divisions: [CGRect], height: CGFloat) -> ClosedRange<CGFloat>? {
    divisions
      .first { $0.minY > .zero && $0.maxY < height }
      .map { $0.minY...$0.maxY }
  }

  /// The halves a fold across the room makes, each ``gap`` clear of it; nil with no fold, beside the rail, and where
  /// either half is shorter than a trackpad's least (``TouchLayout/deck``), as in a small window over the fold, which
  /// lays out as if there were none.
  public var halves: FoldHalves? {
    guard let under = underFold, let fold else {
      return nil
    }
    let desk = rowTop.map { $0 + (row ?? .zero) + Self.gap } ?? under
    return FoldHalves(screen: fold.lowerBound - Self.gap, desk: desk)
  }

  /// Where the keys row stands under a fold across the room, as a height in the room: right below it, over the
  /// trackpad, as a laptop's function keys are over its keys. A keyboard or the strip of typed text takes the row down
  /// to the room's foot, as anywhere, or over the fold where a keyboard leaves them no room under it
  /// (``reach(_:under:in:clear:)``), so neither lies on the crease. Nil then, while the row is hidden, and with no
  /// halves.
  public var rowTop: CGFloat? {
    guard row != nil, cover == nil else {
      return nil
    }
    return underFold
  }

  /// From the keys row standing under a fold up to where the fold starts, which what opens over the row stands clear
  /// of, so nothing of it lies on the crease; zero where the row stands under none, or so far under it that what opens
  /// has its room there, as over a hardware keyboard's bar.
  public var crease: CGFloat {
    guard underFold != nil, let row, let fold else {
      return .zero
    }
    let top = rowTop ?? whole.height - keyboard - row
    guard top >= fold.upperBound, top - fold.upperBound < TouchLayout.deck else {
      return .zero
    }
    return top - fold.lowerBound
  }

  /// The room the picture has at Fit, and has all of past it: ``fitting``, or what of it is above a fold.
  public var screen: CGSize {
    CGSize(width: fitting.width, height: halves?.screen ?? fitting.height)
  }

  /// The share of the room beside the picture at Fit that is before it: half, centred, but where it stands past a fold.
  /// A zoomed picture narrower than the room keeps it, so it leaves Fit from where it stands, and nears the middle only
  /// as it fills the room.
  ///
  /// - Parameter display: The display's size, in any unit: only its shape counts.
  /// - Returns: The share.
  public func lead(display: CGSize) -> CGFloat {
    let centred = PictureFit.frame(display: display, in: screen, top: true)
    let stands = pastFold(centred)
    return stands == centred ? Self.centred : stands.minX / (screen.width - stands.width)
  }

  /// How far up a room's foot what the keys row stands on reaches, with a fold across the room: a keyboard's reach, or
  /// where the row on it, with the strip of typed text over it, would lie on the fold, up to ``gap`` above the fold, so
  /// they stand on the picture's half.
  ///
  /// - Parameters:
  ///   - keyboard: How far up the room's foot the keyboard reaches; zero while none is up.
  ///   - row: What stands on it: the row and the strip over it.
  ///   - height: The room's height.
  ///   - fold: The span a fold across the room takes of its height; nil for none.
  /// - Returns: The reach.
  static func reach(
    _ keyboard: CGFloat,
    under row: CGFloat,
    in height: CGFloat,
    clear fold: ClosedRange<CGFloat>?
  ) -> CGFloat {
    guard keyboard > .zero, let fold else {
      return keyboard
    }
    let foot = height - keyboard
    guard foot > fold.lowerBound - gap, foot - row < fold.upperBound else {
      return keyboard
    }
    return height - fold.lowerBound + gap
  }

  // A picture's frame in the middle of what the room has past a fold down through it, where all of it has room there,
  // as a tall Mac's narrow picture does, so neither it nor what is said over it lies on the crease; else as it is.
  func pastFold(_ picture: CGRect) -> CGRect {
    guard rail == nil, let foldDown, picture.width < whole.width - foldDown.upperBound else {
      return picture
    }
    // Whole points, as anywhere, so its pixels are the screen's.
    let middle = foldDown.upperBound + (whole.width - foldDown.upperBound - picture.width) / 2
    let start = middle.rounded(.up)
    return CGRect(x: start, y: picture.minY, width: picture.width, height: picture.height)
  }

  // Where what stands under the fold starts; nil where the fold makes no two halves.
  private var underFold: CGFloat? {
    guard rail == nil, let fold else {
      return nil
    }
    let above = fold.lowerBound - Self.gap
    let below = whole.height - fold.upperBound - Self.gap
    return min(above, below) >= TouchLayout.deck ? fold.upperBound + Self.gap : nil
  }
}
