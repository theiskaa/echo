import SwiftUI

/// The corner card's sizes: the card in the picture's corner while files go, and in the main window's while Echo
/// updates.
public enum CornerCardLayout {
  /// The most it spreads, past which its words wrap: wider on iOS, whose words are larger, so a short line and its
  /// button keep one line there as on a Mac.
  public static let width: CGFloat = Platform.pick(mac: 300, mobile: 360)
  /// Its symbol's square.
  static let symbol: CGFloat = 20
  /// Its words' inset from its edge: less on the trailing side, where the close button's own circle gives room.
  static let padding = EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 8)
  /// Its distance from the bottom and trailing edges of what it stands on.
  public static let inset = Spacing.m
  /// The lines its main line wraps to before it is cut short, where a presenter doesn't let it run on.
  public static let lines = 2
  /// The gap between the card's top and a note that rises over it.
  static let noteGap = Spacing.s
  /// The least width a card keeps its buttons beside its words in, under which they go under them.
  static let besideWidth: CGFloat = 260
  /// The least width a card beside the pad's corner keeps, under which it stands over the corner instead.
  static let leastWidth: CGFloat = 220
  /// The least room a card shortened to one line takes, under which it stands elsewhere.
  static let leastHeight: CGFloat = 44
  /// The largest text a card shortened to fit a small room shows, past which its words would leave no room again.
  static let shortLargestText = DynamicTypeSize.xxxLarge

  /// How far above the foot of the picture a note over the card stands: a gap over the card's top where the card is
  /// measured, else where the card stands on a Mac (``ViewerLayout/noteOverCard``).
  ///
  /// - Parameter cardTop: How far above the picture's foot the card's top stands; nil where it isn't measured.
  /// - Returns: The distance.
  static func overCard(top cardTop: CGFloat?) -> CGFloat {
    cardTop.map { $0 + noteGap } ?? ViewerLayout.noteOverCard
  }

  /// The side of the picture's foot the card stands at on iOS: the right, as on a Mac, or the left where the pad's
  /// corner stands at the picture's right, where the picture is the pad, as beside the rail. Pure.
  ///
  /// - Parameters:
  ///   - padOnPicture: Whether the picture is the pad, as beside the rail (``PicturePad``).
  ///   - leftHanded: Whether the pad's corner stands on its left.
  /// - Returns: The side.
  static func side(padOnPicture: Bool, leftHanded: Bool) -> HorizontalEdge {
    padOnPicture && !leftHanded ? .leading : .trailing
  }
}
