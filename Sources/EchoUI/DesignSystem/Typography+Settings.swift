import SwiftUI

extension Typography {
  /// The control shortcut's line under its title.
  static let cardDetail = Platform.pick(mac: Font.system(size: 11), mobile: Font.footnote)
  /// In the Mac's Settings: the page's name in the title band, a section's in the sidebar and the one chosen, this
  /// Mac's at the sidebar's top and the line under it.
  static let settingsTitle = Font.system(size: 15, weight: .bold)
  static let settingsSection = Font.system(size: 13)
  static let settingsSectionChosen = Font.system(size: 13, weight: .semibold)
  static let settingsThisMac = Font.system(size: 13, weight: .semibold)
  static let settingsStanding = Font.system(size: 11)
  /// This Mac's icon there, a paired device's on its card on Devices, and the chevrons of Back and Forward.
  static let sidebarMac = Font.system(size: 22)
  static let deviceSymbol = Font.system(size: 17)
  static let settingsStep = Font.system(size: 14, weight: .semibold)
  /// A row's name there, one that heads its page, the line under it, and a group's title.
  static let settingsRow = Font.system(size: 13)
  static let settingsHead = Font.system(size: 13, weight: .semibold)
  static let settingsDetail = Font.system(size: 11)
  static let settingsGroup = Font.system(size: 13, weight: .bold)
  /// This Mac's name at the head of its page, and where it stands under it.
  static let settingsMacName = Font.system(size: 26, weight: .bold)
  static let settingsMacStanding = Font.system(size: 13)
  /// A card's name there, as a paired device's, and a permission's on its card.
  static let settingsCardName = Font.system(size: 13, weight: .semibold)
  static let settingsPermission = Font.system(size: 15, weight: .semibold)
  /// One of a few tiles to choose between: its symbol, its name, and its name while it is the one chosen.
  static let settingsChoiceSymbol = Font.system(size: 16, weight: .medium)
  static let settingsChoice = Font.system(size: 11)
  static let settingsChoiceChosen = Font.system(size: 11, weight: .semibold)
  /// Under a small drawing, and under a colour's tile, heavier for the one chosen.
  static let settingsCaption = Font.system(size: 11)
  static let settingsCaptionChosen = Font.system(size: 11, weight: .semibold)
  /// In the small drawings of where the status colour shows: a word, the word chosen, and a device's symbol.
  static let settingsPlace = Font.system(size: 11, weight: .medium)
  static let settingsPlaceChosen = Font.system(size: 11, weight: .semibold)
  static let settingsPlaceSymbol = Font.system(size: 12)
  /// A chip of what a device may do: its symbol and its word.
  static let settingsChipSymbol = Font.system(size: 10, weight: .semibold)
  static let settingsChip = Font.system(size: 11, weight: .medium)
  /// The frames a second beside Save Energy's switch, and the arrow between the two.
  static let settingsFrames = Font.system(size: 12, weight: .semibold, design: .rounded)
  static let settingsFramesArrow = Font.system(size: 10, weight: .bold)
  /// Zoom to Type's drawing: the word typed large, and the arrow before it.
  static let settingsZoomWord = Font.system(size: 20, weight: .medium)
  static let settingsZoomArrow = Font.system(size: 11, weight: .bold)
  /// How to turn a permission on: a step's number, and its words.
  static let settingsTurnOnNumber = Font.system(size: 13, weight: .bold, design: .rounded)
  static let settingsTurnOnStep = Font.system(size: 13)
  /// A row's name in a group on the main window's card.
  static let settingName = Font.system(size: 13)
  /// A group's label on the main window's card, in the label's colour as System Settings has it.
  static let groupLabel = Font.system(size: 13, weight: .bold)
  /// The chevrons on their circle at the end of a menu's choice.
  static let choiceChevron = Font.system(size: 10, weight: .bold)
  /// A large key cap's symbol, such as ⌘, and its word, such as Esc, smaller as a word is wider.
  static let keySymbol = Font.callout.weight(.semibold)
  static let keyWord = Font.footnote.weight(.semibold)
  /// The same on the control shortcut's keys on Keyboard in the Mac's Settings, and the plus between two.
  static let grandKeySymbol = Font.system(size: 24, weight: .medium, design: .rounded)
  static let grandKeyWord = Font.system(size: 15, weight: .medium, design: .rounded)
  static let grandKeyPlus = Font.system(size: 14, weight: .medium)
  /// The same on a key in a drawing in the Mac's Settings.
  static let smallKeySymbol = Font.system(size: 13, weight: .medium)
  static let smallKeyWord = Font.system(size: 12, weight: .medium)
  /// Where a row stands, at its end before a chevron: as large as a row's name, and regular. Only iOS
  /// draws it, on a sheet's pages, where a name is in running text.
  static let rowValue = Platform.pick(mac: Font.system(size: 13), mobile: Font.body)
  /// The chevron at the end of a row that opens a page.
  static let chevron = Platform.pick(
    mac: Font.system(size: 11, weight: .semibold),
    mobile: Font.footnote.weight(.semibold)
  )
  /// A choice's name under its tile, as Pointing's.
  static let choiceTitle = Platform.pick(mac: Font.system(size: 12), mobile: Font.footnote)
}
