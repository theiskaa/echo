import SwiftUI

/// The type scale: SF Pro, with monospaced digits wherever a number changes.
/// On iOS a token with two values takes a text style, so it grows with the person's text size.
enum Typography {
  /// A viewer state's title.
  static let stateTitle = Platform.pick(mac: Font.system(size: 17, weight: .semibold), mobile: Font.title2.bold())
  /// Headers, the viewer's name.
  static let headline = Platform.pick(mac: Font.system(size: 13, weight: .semibold), mobile: Font.headline)
  /// Row text.
  static let body = Platform.pick(mac: Font.system(size: 13), mobile: Font.body)
  /// A symbol on one of the buttons a narrow bar ends with, as large as the system draws a bar button's.
  static let barGlyph = Font.body.weight(.medium)
  /// A Mac's or a row's name.
  static let name = Platform.pick(mac: Font.system(size: 13, weight: .medium), mobile: Font.callout.weight(.medium))
  /// Buttons and the header's controls.
  static let callout = Platform.pick(
    mac: Font.system(size: 12, weight: .medium),
    mobile: Font.subheadline.weight(.semibold)
  )
  /// A callout's title in the panel.
  static let calloutTitle = Platform.pick(
    mac: Font.system(size: 12, weight: .semibold),
    mobile: Font.subheadline.weight(.semibold)
  )
  /// Smaller running text: status lines, a state's explanation.
  static let small = Platform.pick(mac: Font.system(size: 12), mobile: Font.subheadline)
  /// The title of the card of the Mac's windows.
  static let windowCardTitle = Font.title2.weight(.bold)
  /// The symbol in the circle beside a small title.
  static let miniButton = Font.caption.weight(.semibold)
  /// Take Control's words under its round button at a rail's foot, on two lines in a key's width.
  static let railWords = Font.caption.weight(.semibold)
  /// Row details.
  static let caption = Platform.pick(mac: Font.system(size: 11), mobile: Font.footnote)
  /// A caption a step smaller, where that keeps it on one line.
  static let captionTight = Font.caption
  /// The mark of a Mac's sound in the bar on iOS: no taller than the line of its name or of where it stands.
  static let soundMark = Font.caption
  /// A viewer state's help line, when the fix is on the other Mac.
  static let help = Platform.pick(mac: Font.system(size: 12), mobile: Font.footnote)
  /// The path in a help line, such as Echo Settings › Devices.
  static let helpStrong = Platform.pick(
    mac: Font.system(size: 12, weight: .semibold),
    mobile: Font.footnote.weight(.semibold)
  )
  /// A section label such as "Your Devices".
  static let section = Platform.pick(
    mac: Font.system(size: 11, weight: .semibold),
    mobile: Font.footnote.weight(.semibold)
  )
  /// The prompt's code's size, which its spacing follows.
  static let promptCodeSize: CGFloat = 26
  /// The approval code on the prompt.
  static let promptCode = Font.system(size: promptCodeSize, weight: .semibold)
    .monospacedDigit()
  /// The viewer's code's size, which its spacing follows. Fixed on iOS too, where it doesn't grow with the person's
  /// text size: larger, it wouldn't fit a message's width.
  static let viewerCodeSize: CGFloat = Platform.pick(mac: 26, mobile: 52)
  /// The code's size where it has a page as wide as an iPad's, to read from the other Mac.
  static let pageCodeSize: CGFloat = 64
  /// The approval code in the viewer, at its size.
  static func viewerCode(_ size: CGFloat) -> Font {
    Font.system(size: size, weight: .semibold)
      .monospacedDigit()
  }
  /// The stats card. Fixed on iOS too, where it doesn't grow with the person's text size: at this size already, its
  /// lines fit a wide Mac's picture on an upright 375-point phone only in two columns.
  static let stats = Font.system(size: 11, weight: .medium)
    .monospacedDigit()
  /// A number to glance at in the stats on the pad.
  static let padStatsGlance = Font.title2.weight(.semibold)
    .monospacedDigit()
  /// A value in the stats on the pad, and a glanced number's unit.
  static let padStatsValue = Font.footnote.weight(.medium)
    .monospacedDigit()
  /// What a value in the stats on the pad measures.
  static let padStatsLabel = Font.footnote
  /// The symbol beside the saving card's words, as tall as its title and the start of the line under it.
  static let savingSymbol = Platform.pick(mac: Font.system(size: 18, weight: .medium), mobile: Font.title2)
  /// A key's glyph or name on its key in a shortcut's form.
  static let shortcutTile = Font.body.weight(.semibold)
  /// The key caps in notes.
  static let keyCap = Platform.pick(mac: Font.system(size: 11), mobile: Font.caption2)
  /// A key's symbol on the keys row, at its size as the key's text style grows it: regular, one weight for every key.
  /// Only iOS draws the row.
  ///
  /// - Parameter size: Its size, in points.
  /// - Returns: The font.
  static func rowKey(_ size: CGFloat) -> Font {
    Font.system(size: size)
  }
  /// A key's word on the keys row, as "F5": medium, as it is set smaller than the symbols, so its lines are as thick
  /// as theirs.
  ///
  /// - Parameter size: Its size, in points.
  /// - Returns: The font.
  static func rowWord(_ size: CGFloat) -> Font {
    Font.system(size: size, weight: .medium)
  }
  /// What the person says as they talk to type, read at a glance.
  ///
  /// - Parameter size: How large the person chose it.
  /// - Returns: The font.
  static func talkWords(_ size: TalkSize) -> Font {
    Font.title
      .weight(.medium)
      .scaled(by: TalkLayout.share(size))
  }
  /// The same on one line in the keys row.
  ///
  /// - Parameter size: How large the person chose it.
  /// - Returns: The font.
  static func talkLine(_ size: TalkSize) -> Font {
    Font.title3
      .weight(.medium)
      .scaled(by: TalkLayout.share(size))
  }
  /// The title over the panel of the Mac's commands.
  static let rowCommandsTitle = Font.subheadline.weight(.semibold)
  /// The name of the command on a line of its own at the panel's foot.
  static let rowLastCommand = Font.subheadline.weight(.medium)
  /// The title over a group in the list of every key.
  static let keysGroupTitle = Font.footnote.weight(.semibold)
  /// A key's name under its cap in the list of every key.
  static let keyName = Font.caption
  /// A command's name on the panel of the Mac's commands.
  static let rowCommandName = Font.caption.weight(.medium)
  /// A command's keys under its name, as a Mac's menu writes them.
  static let rowCommandKeys = Font.caption2
  /// The name in a pressed key's callout on the keys row.
  static let rowCallout = Font.subheadline.weight(.medium)

  /// Extra space between the lines of running text, so it sets as loosely as drawn: caption 11/15, body 13/18.
  /// None on iOS, where a text style carries its own leading.
  static let captionLeading: CGFloat = Platform.pick(mac: 2, mobile: 0)
  static let bodyLeading: CGFloat = Platform.pick(mac: 2, mobile: 0)

  /// The spacing of a code's digits, a share of its size. On iOS, the share that sets the viewer's digits 6 pt apart.
  static let codeSpacing: CGFloat = Platform.pick(mac: 0.28, mobile: 6 / viewerCodeSize)
  /// The least share of its size that words kept on one line shrink to where their room is narrow: a code, an address.
  static let oneLineLeastScale: CGFloat = 0.5
  /// The least share of its size that a Mac's name shrinks to in the bar over a visit, 14.5 pt of 17, before it is cut.
  static let nameLeastScale: CGFloat = 0.85
  /// The least share of its size that where a Mac stands shrinks to under its name.
  static let stateLeastScale: CGFloat = 0.8
  /// The gap between a name and the line under it.
  static let lineGap: CGFloat = 1
  /// Echo's name beside its mark, the title at the leading end of the home's bar on iOS (``HomeLockup``): larger
  /// than the bar's own title, at its weight.
  static let homeLockup = Font.system(HomeLayout.lockupGrowth, weight: .semibold)
  /// The symbol of Add a Device, floating at the foot of the home on iOS (``HomeAddButton``).
  static let homeAdd = Font.title.weight(.medium)
  /// The symbol on one of the home's own round buttons in the bar, as large as the system draws the gear on the
  /// bar's own round button there (measured on iOS 27.2 at the default text size), larger than ``barGlyph``.
  static let homeBar = Font.title2.weight(.medium)
  /// The ✕ in the round button that closes a sheet on iOS: its button keeps its size, so it does too.
  static let sheetClose = Font.system(size: 17, weight: .medium)
  /// The sign on the open Mac's picture that a tap shows it large, which keeps its size as the picture does.
  static let pictureSign = Font.system(size: 11, weight: .bold)
  /// The name on the card of the Mac opened last: the first of these in which it keeps to one line.
  static let cardName = [Font.title3.bold(), headline, small.bold()]
  /// The sign on the handle at a side of full screen, which keeps its size as the handle does.
  static let fullScreenHandle = Font.system(size: 14, weight: .semibold)
  /// The info button at the end of a Mac's row on the home.
  static let rowInfo = Font.title2
}
