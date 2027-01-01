import SwiftUI

/// The corner card's sizes: the card in the picture's corner while files go, and in the main window's while Echo
/// updates.
public enum CornerCardLayout {
  /// The most it spreads, past which its words wrap: wider on iOS, whose words are larger, so a short line and its
  /// button keep one line there as on a Mac.
  public static let width: CGFloat = Platform.pick(mac: 300, mobile: 360)
  /// The most it spreads over or under the keys row, whose cards it lines up with up to here: the standard row's
  /// 472 pt.
  static let widthUnder: CGFloat = 480
  /// Its symbol's square.
  static let symbol: CGFloat = 20
  /// Its words' inset from its edge: less on the trailing side, where the close button's own circle gives room.
  static let padding = EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 8)
  /// Its words' inset in the keys row's line, whose height holds its two lines so.
  static let linePadding = EdgeInsets(top: 2, leading: 14, bottom: 2, trailing: 6)
  /// Its words' inset there once they grow it past the row.
  static let grownPadding = EdgeInsets(top: 8, leading: 14, bottom: 8, trailing: 6)
  /// Its distance from the bottom and trailing edges of what it stands on.
  public static let inset = Spacing.m
  /// How tall a card of two lines stands with its buttons under them, at the text's usual size.
  static let stacked: CGFloat = 90
  /// What it takes of the pad with its line and the line under it, the gap to the next card included.
  static let padRoom: CGFloat = 62
  /// The same at an accessibility size, with its buttons under its words: on an iPhone SE its tallest, Saved over a
  /// long place, takes 158 pt at ``largestText``, measured on iOS 27.
  static let padRoomStacked: CGFloat = 166
  /// The least height of the page's ground the card stands on: its line and the line under it, or at an
  /// accessibility size those with its buttons under them.
  ///
  /// - Parameter size: The text's size.
  /// - Returns: The height.
  static func leastUnder(at size: DynamicTypeSize) -> CGFloat {
    padRoom(at: size)
  }

  /// Its distance from the pad's top and sides, where it stands on the pad under the picture.
  static let padInset = Spacing.s
  /// The gap between the card's top and a note that rises over it.
  static let noteGap = Spacing.s
  /// The least width a card keeps its buttons beside its words in, under which they go under them: Send Again and ✕
  /// leave the words 84 pt of it, and less breaks even a short file name.
  static let besideWidth: CGFloat = 300
  /// The least width of a card in the keys row's line, where its words go smaller instead.
  static let lineWidth: CGFloat = 260
  /// The least width a card beside the pad's corner keeps, under which it stands over the corner instead.
  static let leastWidth: CGFloat = 220
  /// The least room a card shortened to one line takes, under which it stands elsewhere.
  static let leastHeight: CGFloat = 44
  /// The largest text a card shortened to fit a small room shows, past which its words would leave no room again.
  static let shortLargestText = DynamicTypeSize.xxxLarge

  /// The largest text any other shows: past it a card on a phone's pad leaves a finger no room.
  static let largestText = ControlLayout.noteLargestText

  /// What it takes of the pad, the gap to the next card included: ``padRoom``, or with its buttons under its words at
  /// an accessibility size ``padRoomStacked``.
  ///
  /// - Parameter size: The text's size.
  /// - Returns: The room.
  static func padRoom(at size: DynamicTypeSize) -> CGFloat {
    size.isAccessibilitySize ? padRoomStacked : padRoom
  }

  /// How the card fits a room so wide with its text at a size: its buttons beside its words, or under them where the
  /// room is too narrow for both or the text is at an accessibility size, so the words have the card's whole width.
  ///
  /// - Parameters:
  ///   - width: The room's width.
  ///   - size: The text's size.
  /// - Returns: The fit.
  static func fit(width: CGFloat, at size: DynamicTypeSize) -> CornerCardFit {
    width < besideWidth || size.isAccessibilitySize ? .stacked : .whole
  }

  /// Whether the card stands on the pad under the picture rather than on the picture: where what it leaves of the pad
  /// is still as tall as a zoom ever leaves one (``PadRoom/least(across:)``), room for every gesture or for Take
  /// Control, or on a phone's at an accessibility size, when the card would cover half of a small iPhone's picture, its
  /// inset alone; and the trackpad's lesson isn't on it.
  ///
  /// - Parameters:
  ///   - pad: The pad as it is drawn; nil while none is.
  ///   - taken: What the stats' numbers over the card take of it, while they stand there.
  ///   - lesson: Whether the trackpad's lesson runs.
  ///   - size: The text's size.
  /// - Returns: Whether it does.
  static func onPad(_ pad: CGRect?, taken: CGFloat, lesson: Bool, at size: DynamicTypeSize) -> Bool {
    guard let pad, !lesson else {
      return false
    }
    let covers = size.isAccessibilitySize && pad.width < TouchLayout.padWide
    let least = covers ? padInset : PadRoom.least(across: pad.width)
    return pad.height - taken - padRoom(at: size) >= least
  }

  /// How far in from the pad's top the pad's own note stands: under the cards there, the stats and the files card.
  ///
  /// - Parameter cards: How tall the cards stand together, as they were measured; nil while none is on the pad.
  /// - Returns: The inset.
  static func padNoteTop(cards: CGFloat?) -> CGFloat {
    cards.map { padInset + $0 + noteGap } ?? TouchLayout.padNoteInset
  }

  /// How far in from the pad's top the room begins whose middle holds the pad's words and Take Control: at the top
  /// while the cards there end clear of them, so a card that comes moves neither, else under the cards.
  ///
  /// - Parameters:
  ///   - cards: How tall the cards stand together, as they were measured; nil while none is on the pad.
  ///   - pad: The pad's height.
  ///   - least: The least room the words take, with Take Control over them or alone, the gaps round them included.
  /// - Returns: The inset.
  static func padMiddleTop(cards: CGFloat?, pad: CGFloat, least: CGFloat) -> CGFloat {
    let under = padNoteTop(cards: cards)
    return cards == nil || under <= (pad - least) / 2 ? .zero : under
  }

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
