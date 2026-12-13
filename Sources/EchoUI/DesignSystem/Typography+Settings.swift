import SwiftUI

extension Typography {
  /// The line at the top of a Settings page saying what it is for, and About's note; on iOS a text style, so About's
  /// note grows with the person's text size.
  static let settingsLead = Platform.pick(mac: Font.system(size: 12), mobile: Font.subheadline)
  /// A row's detail in the Mac's Settings, and a group's footnote there.
  static let cardDetail = Font.system(size: 11.5)
  /// A group's label in the Mac's Settings.
  static let groupLabel = Font.system(size: 11.5, weight: .semibold)
  /// The version at the sidebar's foot.
  static let sidebarVersion = Font.system(size: 10.5)
  /// A large key cap's symbol, such as ⌘, and its word, such as Esc, smaller as a word is wider.
  static let keySymbol = Font.system(size: 16, weight: .semibold)
  static let keyWord = Font.system(size: 13, weight: .semibold)
  /// The extra leading of a Settings page's running lines: 12/17 and 11.5/16. None on iOS, where a text style
  /// carries its own.
  static let settingsLeading: CGFloat = Platform.pick(mac: 3, mobile: 0)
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
