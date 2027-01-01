import SwiftUI

/// Where the card of what the person says stands in full screen, and how large, in the room the glass leaves it
/// (``FullScreenTalk``): wherever they drag it, as large as they pull it, and all of it in sight always. On a Duo half
/// open it stands on the side of the fold its middle is on, and goes back where they left it once the fold is gone.
/// Pure.
struct TalkCardLayout: Equatable {
  /// What a finger does with the card, by how far it went since it landed.
  enum Held: Equatable {
    /// It drags the card.
    case moving(CGSize)
    /// It pulls the card's corner.
    case sizing(CGSize)

    /// Whether it pulls the card's corner.
    var sizes: Bool {
      if case .sizing = self { true } else { false }
    }
  }

  /// The corner the grip stands at: the one toward the middle of the room, or of its side of a fold, so there is room
  /// to pull it to.
  struct Grip: Hashable {
    /// Whether it is on the right.
    var right: Bool
    /// Whether it is at the foot.
    var low: Bool
  }

  /// How wide the card is until the person makes it otherwise: about twenty-five letters a line beside the keys. Set
  /// by eye, not measured.
  static let width: CGFloat = 440
  /// The narrowest it goes: the keys and about ten letters a line beside them.
  static let leastWidth: CGFloat = 280
  /// The most of the room's height it takes.
  static let mostHeight = 0.6
  /// How many lines of words it has room for until the person makes it otherwise, and a line of them at the default
  /// text size, as the system sets it.
  static let lines = 2
  static let line: CGFloat = 25
  /// The fewest lines that stand over the keys, rather than beside them.
  static let stackLines = 3
  /// The room round the words and the keys, and between the two.
  static let inset = Spacing.m
  static let gap = Spacing.s
  /// How much of a drag past where it can go the card follows, and the most it does, in points.
  static let give = 0.2
  static let mostGive = Spacing.xxl
  /// How far a finger on it moves before it drags it rather than taps a word. Not measured.
  static let slack: CGFloat = 8
  /// The grabber at its top, and its room there.
  static let grabber = CGSize(width: 32, height: 4)
  static let grabberInset = Spacing.xs
  /// How much of a whole circle the grip is: a quarter, less its round ends.
  static let gripArc = 0.02...0.23
  /// The grip: an arc round the corner, this far out from it and this thick, over a wider one of the page's colour, so
  /// it shows over any picture; and the room a finger finds it in, how far out from the corner that room's middle is.
  static let gripGap = Spacing.xs
  static let gripInk: CGFloat = 3
  static let gripGround: CGFloat = 6
  static let gripReach = ControlLayout.largeButton
  static let gripOut = Spacing.s
  /// How far under its place it comes from, and goes back to.
  static let comes = Spacing.xl
  /// How much larger or smaller an assistive technology makes it at once.
  static let step: CGFloat = 40

  /// The room it stands in.
  let room: CGSize
  /// A key's height, as scaled.
  let key: CGFloat
  /// A line of the words' height, as scaled and as large as the person chose them.
  let line: CGFloat
  /// The places where the display divides, with their margins, in the room's space; none while it is flat.
  var folds: [CGRect] = []
  /// The corner a resize left the grip at, where it stays until the card is moved; nil to stand by where the card does.
  var pulled: Grip?

  /// Where it stands.
  ///
  /// - Parameters:
  ///   - place: Where the person left it.
  ///   - held: What a finger does with it now; nil without one.
  /// - Returns: Its frame in the room.
  func frame(_ place: TalkPlace, held: Held? = nil) -> CGRect {
    frame(place, held: held, past: Self.mostGive)
  }

  // Where it stands with a finger on it, no further past where it can go than so many points.
  private func frame(_ place: TalkPlace, held: Held?, past: CGFloat) -> CGRect {
    let rest = rest(place)
    return switch held {
    case nil: rest
    case .moving(let way): moved(rest, by: way, past: past)
    case .sizing(let way): sized(rest, by: way, at: grip(place), past: past)
    }
  }

  // Where it stands with no finger on it, clear of a fold.
  private func rest(_ place: TalkPlace) -> CGRect {
    let size = CGSize(
      width: Self.kept(place.width ?? Self.width, in: widths(room.width)),
      height: Self.kept(place.height ?? tall(Self.lines), in: heights(room.height))
    )
    let left = CGRect(
      origin: CGPoint(
        x: Self.kept(place.x, in: 0...1) * max(.zero, room.width - size.width),
        y: Self.kept(place.y, in: 0...1) * max(.zero, room.height - size.height)
      ),
      size: size
    )
    let part = part(left)
    let (width, height) = (min(size.width, part.width), min(size.height, part.height))
    return CGRect(
      x: Self.kept(left.minX, in: part.minX...max(part.minX, part.maxX - width)),
      y: Self.kept(left.minY, in: part.minY...max(part.minY, part.maxY - height)),
      width: width,
      height: height
    )
  }

  // The part of the room on the card's side of a fold.
  private func part(_ frame: CGRect) -> CGRect {
    FoldSide.part(at: CGPoint(x: frame.midX, y: frame.midY), of: room, folds: folds)
  }

  /// Where it stays once the finger lifts, all of it in the room.
  ///
  /// - Parameters:
  ///   - place: Where it stood.
  ///   - held: What the finger did (``letGo(_:gone:thrown:)``).
  /// - Returns: The place to keep.
  func place(_ place: TalkPlace, letGo held: Held) -> TalkPlace {
    let frame = frame(place, held: held, past: .zero)
    var next = place
    if held.sizes {
      next.width = frame.width
      next.height = frame.height
    }
    next.x = Self.share(frame.minX, of: room.width - frame.width) ?? place.x
    next.y = Self.share(frame.minY, of: room.height - frame.height) ?? place.y
    return next
  }

  /// What a finger did with the card as it lifted: a card let go on its way flies on as far as it was thrown, and a
  /// corner stays where the finger left it, as a size thrown ends as one nobody chose.
  ///
  /// - Parameters:
  ///   - held: What the finger does, by how far it goes.
  ///   - gone: How far it went.
  ///   - thrown: How far it would go on to.
  /// - Returns: What it did.
  static func letGo(_ held: (CGSize) -> Held, gone: CGSize, thrown: CGSize) -> Held {
    let last = held(gone)
    return last.sizes ? last : held(thrown)
  }

  /// The place with the card one step larger or smaller, for an assistive technology.
  ///
  /// - Parameters:
  ///   - place: Where it stands.
  ///   - larger: Whether it is to be larger.
  /// - Returns: The place to keep.
  func stepped(_ place: TalkPlace, larger: Bool) -> TalkPlace {
    let grip = grip(place)
    let step = larger ? Self.step : -Self.step
    let way = CGSize(width: grip.right ? step : -step, height: grip.low ? step : -step)
    return self.place(place, letGo: .sizing(way))
  }

  /// The corner the grip stands at: where a resize left it, else toward the middle.
  ///
  /// - Parameter place: Where the card stands.
  /// - Returns: The corner.
  func grip(_ place: TalkPlace) -> Grip {
    if let pulled {
      return pulled
    }
    let rest = rest(place)
    let part = part(rest)
    let x = Self.share(rest.minX - part.minX, of: part.width - rest.width) ?? place.x
    let y = Self.share(rest.minY - part.minY, of: part.height - rest.height) ?? place.y
    return Grip(right: x <= 0.5, low: y < 0.5)
  }

  /// Where the middle of the room a finger finds the grip in is.
  ///
  /// - Parameters:
  ///   - grip: The corner it stands at.
  ///   - frame: The card's frame.
  /// - Returns: The point in the room.
  func grip(_ grip: Grip, on frame: CGRect) -> CGPoint {
    CGPoint(
      x: grip.right ? frame.maxX + Self.gripOut : frame.minX - Self.gripOut,
      y: grip.low ? frame.maxY + Self.gripOut : frame.minY - Self.gripOut
    )
  }

  /// Whether the keys stand under the words rather than beside them: once the card is tall enough for a few lines over
  /// them, so the words have its whole width.
  ///
  /// - Parameter height: How tall it is.
  /// - Returns: Whether they do.
  func stacks(in height: CGFloat) -> Bool {
    over(height) >= Self.stackLines
  }

  /// How many lines of words it has room for.
  ///
  /// - Parameter height: How tall it is.
  /// - Returns: The most lines, one at least.
  func lines(in height: CGFloat) -> Int {
    stacks(in: height) ? over(height) : max(1, lines(of: height - Self.inset * 2))
  }

  // How many lines stand over the keys.
  private func over(_ height: CGFloat) -> Int {
    lines(of: height - Self.inset * 2 - Self.gap - key)
  }

  private func lines(of height: CGFloat) -> Int {
    Int(max(.zero, height) / max(1, line))
  }

  private func moved(_ rest: CGRect, by way: CGSize, past: CGFloat) -> CGRect {
    CGRect(
      origin: CGPoint(
        x: Self.held(rest.minX + way.width, in: 0...max(.zero, room.width - rest.width), past: past),
        y: Self.held(rest.minY + way.height, in: 0...max(.zero, room.height - rest.height), past: past)
      ),
      size: rest.size
    )
  }

  // The corner across from the grip stays where it is, and the grip goes no further than a fold.
  private func sized(_ rest: CGRect, by way: CGSize, at grip: Grip, past: CGFloat) -> CGRect {
    let part = part(rest)
    let wide = rest.width + (grip.right ? way.width : -way.width)
    let tall = rest.height + (grip.low ? way.height : -way.height)
    let size = CGSize(
      width: Self.held(wide, in: widths(grip.right ? part.maxX - rest.minX : rest.maxX - part.minX), past: past),
      height: Self.held(tall, in: heights(grip.low ? part.maxY - rest.minY : rest.maxY - part.minY), past: past)
    )
    return CGRect(
      origin: CGPoint(
        x: grip.right ? rest.minX : rest.maxX - size.width,
        y: grip.low ? rest.minY : rest.maxY - size.height
      ),
      size: size
    )
  }

  private func widths(_ most: CGFloat) -> ClosedRange<CGFloat> {
    let least = min(Self.leastWidth, room.width)
    return least...max(least, most)
  }

  private func heights(_ most: CGFloat) -> ClosedRange<CGFloat> {
    let least = tall(1)
    return least...max(least, min(most, room.height * Self.mostHeight))
  }

  // How tall it is with so many lines, the keys beside them whole.
  private func tall(_ lines: Int) -> CGFloat {
    max(key, line * CGFloat(lines)) + Self.inset * 2
  }

  private static func kept(_ value: CGFloat, in range: ClosedRange<CGFloat>) -> CGFloat {
    min(max(value, range.lowerBound), range.upperBound)
  }

  // As far as the finger has it, held back past either end.
  private static func held(_ value: CGFloat, in range: ClosedRange<CGFloat>, past: CGFloat) -> CGFloat {
    let end = kept(value, in: range)
    return end + kept((value - end) * give, in: -past...past)
  }

  // How much of its way it went; nil where it has none.
  private static func share(_ gone: CGFloat, of way: CGFloat) -> CGFloat? {
    way > 0 ? kept(gone / way, in: 0...1) : nil
  }
}
