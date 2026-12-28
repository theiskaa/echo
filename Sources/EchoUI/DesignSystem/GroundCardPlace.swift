import SwiftUI

/// Where the files card stands on the page's own ground round a picture under the bar on iOS, so it covers none of the
/// picture and takes no colour from it: in the keys row's line, beside the keys, from them to where the picture ends;
/// where the keys leave too little beside them, as on an upright iPad, under them and as wide as they are, where the
/// picture leaves that room empty and no trackpad stands there; and in their own place while nothing stands there. The
/// keys never move for it, and no fold runs through it. Under the keys the tip about them stands there too, over the
/// card, where the ground has the height for both. Pure.
struct GroundCardPlace: Equatable {
  /// The least the cards under the keys keep of the screen's foot, as iOS's own bars there do.
  static let edge: CGFloat = 20

  /// Whether it stands in the keys row's line, as tall as the row, rather than under it.
  var inLine: Bool
  /// The room it has, in the picture's whole room: in the row's line, as wide as it spreads and as tall as the row;
  /// under it, down to ``edge`` from the screen's foot, a little into the home indicator's room, so the tip and the
  /// files card both stand there on the smaller iPhones too.
  var frame: CGRect
  /// How far before the frame's trailing edge the picture ends, where the card ends too while its words fit so.
  var short: CGFloat = .zero

  /// The corner the card keeps as it grows past the room it has: its foot in the row's line, so it grows up over the
  /// picture's foot rather than off the room's or under a keyboard; its top under the row.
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

  /// Whether the tip about the keys stands on the ground too, rather than over the keys and the picture's foot: under
  /// them, where the ground is as tall as the tip and the files card under it, whether or not one shows, so the tip
  /// never moves as one comes or goes.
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
  ///   - margin: How far the room's foot is from the screen's.
  /// - Returns: The place; nil where the ground has no room for the card, or no row's place stands.
  static func place(
    in room: PictureRoom,
    display: CGSize,
    rests: Bool,
    keys: ClosedRange<CGFloat>?,
    fold: ClosedRange<CGFloat>? = nil,
    laneEnd: CGFloat? = nil,
    at size: DynamicTypeSize,
    key: CGFloat = KeyRowLayout.key,
    margin: CGFloat = .zero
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
    let left = room.whole.height - room.keyboard - under
    guard !room.hasDeck(display: display), left >= CornerCardLayout.leastUnder(at: size) else {
      return nil
    }
    let cards = keys.map { $0.upperBound - $0.lowerBound } ?? .zero
    let span = centred(min(max(cards, CornerCardLayout.width), CornerCardLayout.widthUnder), in: width, fold: fold)
    // Under a keyboard, or on a fold, there is no such margin to take.
    let down = left + (room.keyboard == .zero ? max(.zero, margin - edge) : .zero)
    let frame = CGRect(x: span.lowerBound, y: under, width: span.upperBound - span.lowerBound, height: down)
    return GroundCardPlace(inLine: false, frame: frame)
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
