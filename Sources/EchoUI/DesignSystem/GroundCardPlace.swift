import SwiftUI

/// Where the files card stands on the page's own ground round a picture under the bar on iOS, so it covers none of the
/// picture and takes no colour from it: in the keys row's line, beside the keys, from them to where the picture ends;
/// where the keys leave too little beside them, as on an upright iPad, between the picture and the keys and as wide as
/// they are, where no trackpad stands there (``PictureRoom/deckAtFit(display:)``), or under the keys where the picture
/// leaves that room empty, as below a fold; and in their own place while nothing stands there. The keys never move for
/// it, and no fold runs through it. Off the keys' line the tip about them stands there too, over the card, where the
/// ground has the height for both. Pure.
struct GroundCardPlace: Equatable {
  /// Whether it stands in the keys row's line, as tall as the row, rather than over or under it.
  var inLine: Bool
  /// The room it has, in the picture's whole room: in the row's line, as wide as it spreads and as tall as the row;
  /// else all the height the ground has there.
  var frame: CGRect
  /// How far before the frame's trailing edge the picture ends, where the card ends too while its words fit so.
  var short: CGFloat = .zero

  /// The corner the card keeps as it grows past the room it has: its foot in the row's line, so it grows up over the
  /// picture's foot rather than off the room's or under a keyboard; its top elsewhere.
  var anchor: UnitPoint {
    inLine ? .bottomLeading : .topLeading
  }

  /// Where that corner stands in the picture's whole room.
  var corner: CGPoint {
    CGPoint(x: frame.minX, y: inLine ? frame.maxY : frame.minY)
  }

  /// How wide the card is: as far as the picture's end while its words fit so on one line, else as far as it spreads.
  ///
  /// - Parameter natural: How wide its words on one line make it.
  /// - Returns: The width.
  func width(natural: CGFloat) -> CGFloat {
    let toPicture = frame.width - short
    return natural <= toPicture ? toPicture : frame.width
  }

  /// Whether the tip about the keys stands on the ground too, rather than right over the keys: off their line, where
  /// the ground is as tall as the tip and the files card under it, whether or not one shows, so the tip never moves as
  /// one comes or goes.
  ///
  /// - Parameter size: The text's size.
  /// - Returns: Whether it does.
  func holdsTip(at size: DynamicTypeSize) -> Bool {
    !inLine && frame.height - CornerCardLayout.leastUnder(at: size) >= NoteCardLayout.leastUnder(at: size)
  }

  /// Where the card stands.
  ///
  /// - Parameters:
  ///   - room: The picture's room, with the keys row's place at its foot.
  ///   - display: The display's size, in any unit: only its shape counts.
  ///   - rests: Whether the picture rests at Fit.
  ///   - keys: What stands in the row's place, from its leading to its trailing edge; nil while nothing does.
  ///   - fold: The span a fold down through the room takes of its width; nil for none.
  ///   - laneEnd: Where the room past that fold ends, before the row's last cards (``KeyRowParting``); nil for the
  ///     room's own end.
  ///   - size: The text's size.
  ///   - key: A key's height at the text's size, which the least room the card takes beside the keys, and its height
  ///     in a row's place of two lines, go by.
  /// - Returns: The place; nil where the ground has no room for the card, or no row's place stands.
  static func place(
    in room: PictureRoom,
    display: CGSize,
    rests: Bool,
    keys: ClosedRange<CGFloat>?,
    fold: ClosedRange<CGFloat>? = nil,
    laneEnd: CGFloat? = nil,
    at size: DynamicTypeSize,
    key: CGFloat = KeyRowLayout.key
  ) -> GroundCardPlace? {
    guard let row = room.row else {
      return nil
    }
    let width = room.whole.width
    let top = room.rowStand(display: display, rests: rests)
    let across = laneEnd ?? width
    let ends = min(across, rests ? room.fitted(display: display).maxX : width)
    let least = CornerCardLayout.lineWidth * key / KeyRowLayout.key
    if !size.isAccessibilitySize, let line = line(beside: keys, ends: ends, in: across, least: least, fold: fold) {
      let frame = CGRect(
        x: line.span.lowerBound,
        y: top,
        width: line.span.upperBound - line.span.lowerBound,
        height: min(row, KeyRowFit.height(key: key))
      )
      return GroundCardPlace(inLine: true, frame: frame, short: line.short)
    }
    let under = keys == nil ? top : top + row + PictureRoom.gap
    let over = rests ? overKeys(in: room, display: display) : nil
    let ground = over ?? under...max(under, room.whole.height - room.keyboard)
    let height = ground.upperBound - ground.lowerBound
    guard !room.hasDeck(display: display), height >= CornerCardLayout.leastUnder(at: size) else {
      return nil
    }
    let cards = keys.map { $0.upperBound - $0.lowerBound } ?? .zero
    let span = centred(min(max(cards, CornerCardLayout.width), CornerCardLayout.widthUnder), in: width, fold: fold)
    let frame = CGRect(
      x: span.lowerBound,
      y: ground.lowerBound,
      width: span.upperBound - span.lowerBound,
      height: height
    )
    return GroundCardPlace(inLine: false, frame: frame)
  }

  // From the picture at Fit down to what stands at the room's foot, where a trackpad would stand; nil where none would,
  // and with a fold across the room, where the keys stand at the top of the half under it.
  private static func overKeys(in room: PictureRoom, display: CGSize) -> ClosedRange<CGFloat>? {
    guard room.halves == nil else {
      return nil
    }
    let picture = room.fitted(display: display)
    return DeckRule.frame(in: room.fitting, picture: picture, cover: room.cover)
      .map { $0.minY...$0.maxY }
  }

  // The card's span in the row's line, and how far before its end the picture ends: from the keys on, or in the middle
  // of the line with none; nil where the line has too little room for the card.
  private static func line(
    beside keys: ClosedRange<CGFloat>?,
    ends: CGFloat,
    in width: CGFloat,
    least: CGFloat,
    fold: ClosedRange<CGFloat>?
  ) -> (span: ClosedRange<CGFloat>, short: CGFloat)? {
    guard let keys else {
      let span = centred(CornerCardLayout.width, in: width, fold: fold)
      return span.upperBound - span.lowerBound >= least ? (span, .zero) : nil
    }
    let start = max(keys.upperBound + KeyRowLayout.cardGap, fold?.upperBound ?? .zero)
    guard width - start >= least else {
      return nil
    }
    let edge = max(ends, start + least)
    let first = max(start, edge - CornerCardLayout.width)
    let last = min(width, first + CornerCardLayout.width)
    return (first...last, last - edge)
  }

  // The card's span in the middle of the room, or past a fold that would run through it there.
  private static func centred(
    _ most: CGFloat,
    in width: CGFloat,
    fold: ClosedRange<CGFloat>?
  ) -> ClosedRange<CGFloat> {
    let across = min(most, width)
    let first = (width - across) / 2
    guard let fold, first < fold.upperBound, first + across > fold.lowerBound else {
      return first...(first + across)
    }
    return fold.upperBound...min(width, fold.upperBound + across)
  }
}
