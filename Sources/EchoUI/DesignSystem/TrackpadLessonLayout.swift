import SwiftUI

/// The trackpad's lesson: its sizes, and where it stands, on the pad where the pad has room for it, else in a card
/// over the picture's foot, as on a phone held sideways, where the whole room is the trackpad. Pure.
public enum TrackpadLessonLayout {
  /// Where the lesson stands.
  public enum Place: Equatable, Sendable {
    /// On the pad, filling it, in this frame of the picture's room.
    case pad(CGRect)
    /// In a card over the picture's foot.
    case card
  }

  /// How the lesson is drawn where it stands.
  enum Look: Equatable {
    /// On the pad, filling it.
    case pad
    /// In a card over the picture's foot.
    case card
  }

  /// The least height of the pad the lesson stands on: its dots, its picture and its two lines, with room round them.
  static let roomy: CGFloat = 260
  /// The picture of the gesture, on the pad, smaller on a pad with less room, and in the card.
  static let figure = CGSize(width: 260, height: 150)
  static let smallFigure = CGSize(width: 156, height: 90)
  static let cardFigure = CGSize(width: 96, height: 64)
  /// How much of a finger's size the card's smaller picture draws it at.
  static let cardFinger: CGFloat = 0.6
  /// The card's widest, its corner, and the corner of the small pad its picture plays on.
  static let cardWidth: CGFloat = 440
  static let cardCorner = Spacing.xl
  static let cardPadCorner = Spacing.s
  /// How far the card's shadow spreads over the picture.
  static let cardShadow: CGFloat = 12
  /// The room inside the lesson's edge, on the pad and in the card.
  static let padding = Spacing.l
  static let cardPadding = Spacing.m
  /// Between the lesson's parts, and between its two lines.
  static let gap = Spacing.m
  static let lineGap = Spacing.xs
  /// The least Skip takes a touch across and down, as large as the bar's controls do.
  static let skipTouch = ViewerLayout.control + ViewerLayout.controlTouchRoom * 2
  /// The dots of its steps: a dot's size, the step under way's width, and the room between them.
  static let dot: CGFloat = 6
  static let dotNow: CGFloat = 18
  static let dotGap: CGFloat = 6
  /// How faint a step still to come is.
  static let dotAhead = 0.3

  /// The least room the card is given where the picture shows smaller, as a tall Mac's on a phone held sideways: it
  /// reaches past the picture's sides and above its top, so its words and Skip still fit.
  static let cardRoom = CGSize(width: 250, height: 165)

  /// The largest text the card is drawn at: past it, the shortest of its words and Skip no longer fit a phone's
  /// picture held sideways.
  static let cardText = DynamicTypeSize.accessibility1

  /// The ways the lesson may stand in a look, the roomiest first: the gesture at its size, then smaller, then none,
  /// then the words shorter.
  ///
  /// - Parameter look: Where it stands.
  /// - Returns: The ways, in order.
  static func fits(_ look: Look) -> [LessonFit] {
    switch look {
    case .pad:
      [
        LessonFit(figure: .full, words: .whole),
        LessonFit(figure: .small, words: .whole),
        LessonFit(figure: .none, words: .whole),
        LessonFit(figure: .none, words: .short),
        LessonFit(figure: .none, words: .least),
      ]
    case .card:
      [
        LessonFit(figure: .full, words: .whole),
        LessonFit(figure: .none, words: .whole),
        LessonFit(figure: .none, words: .short),
        LessonFit(figure: .none, words: .least),
      ]
    }
  }

  /// The frame the card stands in, its foot over the foot of the picture as it shows: the picture's own frame, or the
  /// card's least room where the picture is smaller, centred on it and kept inside the room.
  ///
  /// - Parameters:
  ///   - picture: The picture as it shows, in the room.
  ///   - room: The room's size.
  ///   - foot: How far above the picture's foot the card stands.
  /// - Returns: The frame, in the room.
  static func card(picture: CGRect, in room: CGSize, foot: CGFloat) -> CGRect {
    let width = min(room.width, max(picture.width, cardRoom.width))
    let x = min(max(.zero, picture.midX - width / 2), room.width - width)
    let top = max(.zero, min(picture.minY, picture.maxY - cardRoom.height))
    let bottom = picture.maxY - foot
    return CGRect(x: x, y: top, width: width, height: max(.zero, bottom - top))
  }

  /// Where the lesson stands.
  ///
  /// - Parameter pad: The pad's frame in the picture's room (``DeckRule``); nil where none shows.
  /// - Returns: The place.
  public static func place(pad: CGRect?) -> Place {
    guard let pad, pad.height >= roomy else {
      return .card
    }
    return .pad(pad)
  }
}
