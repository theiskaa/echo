import SwiftUI

/// The introduction's words.
extension Typography {
  /// The welcome's title, and how close its letters stand, as a share of their size on the Mac.
  static let introductionWelcome = Platform.pick(
    mac: Font.system(size: introductionWelcomeSize, weight: .bold),
    mobile: Font.largeTitle.bold()
  )
  static let introductionWelcomeTracking = Platform.pick(mac: introductionWelcomeSize * -0.023, mobile: 0)
  /// The welcome's title in iOS's wide rooms, at the size its text style has grown this to, which is 44 as it starts.
  static let introductionWideSize: CGFloat = 44
  static func introductionWide(_ size: CGFloat) -> Font {
    Font.system(size: size, weight: .bold)
  }
  /// A page's title, and the same.
  static let introductionTitle = Platform.pick(
    mac: Font.system(size: introductionTitleSize, weight: .bold),
    mobile: Font.title.bold()
  )
  static let introductionTitleTracking = Platform.pick(mac: introductionTitleSize * -0.018, mobile: 0)
  /// The line under a page's title.
  static let introductionLine = Platform.pick(mac: Font.system(size: 16), mobile: Font.body)
  /// The welcome's line, a step larger on the Mac, and what is added between its rows.
  static let introductionWelcomeLine = Platform.pick(mac: Font.system(size: 18), mobile: Font.body)
  static let introductionWelcomeLeading: CGFloat = Platform.pick(mac: 4, mobile: 0)
  /// The small line under a page's middle.
  static let introductionNote = Platform.pick(mac: Font.system(size: 13), mobile: Font.subheadline)
  /// The main button.
  static let introductionMain = Platform.pick(mac: Font.system(size: 15, weight: .semibold), mobile: Font.headline)
  /// The words under the main button that are a button too.
  static let introductionQuiet = body
  /// Back's symbol.
  static let introductionBack = Platform.pick(
    mac: Font.system(size: 15, weight: .medium),
    mobile: Font.title3.weight(.medium)
  )
  /// What a row of a list says under its title.
  static let introductionDetail = Platform.pick(mac: Font.system(size: 13), mobile: Font.subheadline)

  private static let introductionWelcomeSize: CGFloat = 48
  private static let introductionTitleSize: CGFloat = 34
}
