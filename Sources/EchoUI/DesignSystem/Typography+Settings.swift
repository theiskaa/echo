import SwiftUI

extension Typography {
  /// The line at the top of a Settings page saying what it is for, and About's note; on iOS a text style, so About's
  /// note grows with the person's text size.
  static let settingsLead = Platform.pick(mac: Font.system(size: 11), mobile: Font.subheadline)
  /// The control shortcut's line under its title.
  static let cardDetail = Font.system(size: 11.5)
  /// The section's name in the Mac's Settings' title band, after the previous and next section's buttons.
  static let settingsTitle = Font.system(size: 15, weight: .bold)
  /// A row's name in a group on the Mac's Settings, and This Mac's name at the top of Sharing.
  static let settingName = Font.system(size: 13)
  static let summaryName = Font.system(size: 13, weight: .bold)
  /// A group's label in the Mac's Settings, in the label's colour as System Settings has it.
  static let groupLabel = Font.system(size: 13, weight: .bold)
  /// A section's name in the Mac's sidebar, the search's words, and a name the search found under a section.
  static let sidebarSection = Font.system(size: 14)
  static let sidebarSearch = Font.system(size: 13)
  static let sidebarFound = Font.system(size: 12)
  /// The version at the sidebar's foot.
  static let sidebarVersion = Font.system(size: 11)
  /// A large key cap's symbol, such as ⌘, and its word, such as Esc, smaller as a word is wider.
  static let keySymbol = Font.system(size: 16, weight: .semibold)
  static let keyWord = Font.system(size: 13, weight: .semibold)
  /// The extra leading of a Settings page's running lines: 11/15. None on iOS, where a text style carries its own.
  static let settingsLeading: CGFloat = Platform.pick(mac: 2, mobile: 0)
  /// Where a row stands, at its end before a chevron: as large as a row's name, and regular. Only iOS
  /// draws it, on a sheet's pages, where a name is in running text.
  static let rowValue = Platform.pick(mac: Font.system(size: 13), mobile: Font.body)
  /// The chevron at the end of a row that opens a page.
  static let chevron = Platform.pick(
    mac: Font.system(size: 11, weight: .semibold),
    mobile: Font.footnote.weight(.semibold)
  )
  /// A count in a badge at a row's end.
  static let badge = Platform.pick(
    mac: Font.system(size: 11, weight: .medium),
    mobile: Font.subheadline.weight(.medium)
  )
  .monospacedDigit()
  /// A choice's name under its tile, as Pointing's.
  static let choiceTitle = Platform.pick(mac: Font.system(size: 12), mobile: Font.footnote)
}
