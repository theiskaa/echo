import SwiftUI

/// The editor of a Mac's name and icon: a popover wide enough for every icon in one row. On iOS an icon is a finger's
/// size, so they stand in two rows, and the buttons are a row's, so the three of them fit beside each other.
enum EditorLayout {
  static let padding = Spacing.l
  /// Between the figure, the name, the icons and the buttons.
  static let gap = Spacing.m
  /// The Mac drawn at the top, as large as in a viewer message.
  static let figure = ViewerLayout.messageDevice
  static let figureSize = CGSize(width: figure, height: figure)
  /// Between the name's field and the note under it.
  static let noteGap = Spacing.xs
  /// How the note's lines stand where it runs on to more than one, as it does where text grows: centred under the
  /// name. On the Mac it is one line.
  static let noteAlignment = Platform.pick(mac: TextAlignment.leading, mobile: .center)
  /// An icon's tile, and the symbol in it.
  static let choice: CGFloat = Platform.pick(mac: 36, mobile: 44)
  static let choiceIcon: CGFloat = Platform.pick(mac: 17, mobile: 22)
  static let choiceGap = Spacing.xs
  /// The icons side by side: all of them on the Mac, and on iOS half, in two even rows.
  static let columns = Array(
    repeating: GridItem(.flexible(minimum: choice), spacing: choiceGap),
    count: Platform.pick(mac: MacIcon.macs.count, mobile: MacIcon.macs.count / 2)
  )
  /// On the Mac every icon and the gaps between them in one row, with the popover's padding on both sides; on iOS the
  /// most it takes, which the three buttons fit beside each other in on the narrowest iPhone.
  static let width = Platform.pick(mac: choice * icons + choiceGap * (icons - 1) + padding * 2, mobile: 364)
  private static let icons = CGFloat(MacIcon.macs.count)
  /// How far a name changed in place has its field beyond its words, across and up and down: drawn out from the words,
  /// so they stay where the name was.
  static let renameInset = EdgeInsets(top: Spacing.xxs, leading: Spacing.xs, bottom: Spacing.xxs, trailing: Spacing.xs)
  /// Above the buttons, so they stand apart from the icons.
  static let buttonsGap = Spacing.xs
  /// Reset, Cancel and Save: the large buttons of a popover on the Mac, and on iOS a row's, so the three fit.
  static let buttons = Platform.pick(mac: CapsuleButtonStyle.Size.large, mobile: .small)
}
