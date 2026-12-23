import SwiftUI

/// What stands in the middle of the Mac's introduction pages.
extension IntroductionLayout {
  /// A half as its pictures are drawn, in the box; in a narrower one they are drawn smaller.
  static let drawnHalf: CGFloat = 322
  /// The least height a choice's picture takes in such a half.
  static let choicePicture: CGFloat = 176
  /// Where a choice's words stand under its picture, and what is between its title and its detail, and its tick.
  static let choiceWords = EdgeInsets(top: 14, leading: 18, bottom: Spacing.l, trailing: 18)
  static let choiceDetailGap: CGFloat = 3
  /// The edge of the one chosen, and its tick: filled, or an empty circle.
  static let choiceEdge: CGFloat = 2
  static let choiceTick: CGFloat = 18
  static let choiceTickMark: CGFloat = 9
  static let choiceTickRing: CGFloat = 1
  /// The devices sharing this Mac, on one floor in a half ``drawnHalf`` across: how wide each is, how far in it stands,
  /// and the floor from the picture's foot.
  static let sharedMac = DrawnPlace(width: 244, leading: 14, floor: 25)
  static let sharedPad = DrawnPlace(width: 118, leading: 172, floor: 26)
  static let sharedPhone = DrawnPlace(width: 46, leading: 262, floor: 26)
  /// The Mac that shows another's screen.
  static let seeingMac = DrawnPlace(width: 244, leading: 39, floor: 25)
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
