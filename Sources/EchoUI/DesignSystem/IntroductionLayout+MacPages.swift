import SwiftUI

/// What stands in the middle of the Mac's introduction pages.
extension IntroductionLayout {
  /// A half as its pictures are drawn, in the box; in a narrower one they are drawn smaller.
  static let drawnHalf: CGFloat = 322
  /// Round a choice's symbol and words; its symbol where it stands over them, with its icon and corner as shares of it;
  /// between its title and its detail; and the room its tick takes beside its words.
  static let choiceInset = EdgeInsets(top: 14, leading: 18, bottom: Spacing.l, trailing: 18)
  static let choiceTile: CGFloat = 52
  static let choiceTileIcon = 0.5
  static let choiceTileCorner = 0.25
  static let choiceDetailGap: CGFloat = 3
  /// The edge of the one chosen, and its tick: filled, or an empty circle.
  static let choiceEdge: CGFloat = 2
  static let choiceTick: CGFloat = 18
  static let choiceTickMark: CGFloat = 9
  static let choiceTickRing: CGFloat = 1
  static let choiceTickRoom: CGFloat = choiceTick + Spacing.m
  /// The Mac beside the permissions.
  static let allowedMac: CGFloat = 286
  /// The iPad and the iPhone over Show Code, side by side on one floor.
  static let codePad: CGFloat = 150
  static let codePhone: CGFloat = 52
  static let codeDevicesGap: CGFloat = 14

  /// A permission's card: its least height, its inset, its tile, and what is between its parts.
  static let permission: CGFloat = 132
  static let cardInset: CGFloat = 18
  static let permissionTile: CGFloat = 32
  static let permissionTileCorner: CGFloat = 8
  static let permissionTileIcon: CGFloat = 17
  static let permissionDetailGap: CGFloat = 3
  static let permissionAnswer: CGFloat = 30
  static let permissionAnswerGap: CGFloat = 10

  /// The iPhone and iPad's card: under its picture, under its title and over Show Code.
  static let phonePictureGap = Spacing.l
  static let phoneLineGap: CGFloat = 3
  static let phoneButtonGap: CGFloat = 14

  /// The Macs' card: its heading's height, a Mac's row's, the least of the list, which is two rows, and the least of a
  /// line at the card's foot with what is over and under its words.
  static let macsHeading: CGFloat = 46
  static let macsRow: CGFloat = 60
  static let macsLeast = macsRow * 2
  static let macsFoot: CGFloat = 52
  static let macsFootInset = Spacing.s
  /// The least width of the card in which such a line has its button beside it.
  static let macsFootBeside: CGFloat = 280
  /// The spinner where a list has no row yet, and the words beside it.
  static let macsLooking: CGFloat = 28
  static let macsLookingGap: CGFloat = 10
  static let macsLookingSymbol: CGFloat = 20
}
