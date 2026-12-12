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
  /// The dots of its steps: a dot's size, the step under way's width, and the room between them.
  static let dot: CGFloat = 6
  static let dotNow: CGFloat = 18
  static let dotGap: CGFloat = 6
  /// How faint a step still to come is.
  static let dotAhead = 0.3
  /// How far the words shrink where the lesson has no room for them whole, as at the largest text sizes.
  static let leastText = 0.5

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
