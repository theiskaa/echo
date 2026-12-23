import SwiftUI

/// The introduction's words.
extension Typography {
  /// The welcome's title, and how close its letters stand, as a share of their size on the Mac.
  static let introductionWelcome = Platform.pick(
    mac: Font.system(size: introductionWelcomeSize, weight: .semibold),
    mobile: Font.largeTitle.bold()
  )
  static let introductionWelcomeTracking = Platform.pick(mac: introductionWelcomeSize * -0.018, mobile: 0)
  /// A page's title, and the same.
  static let introductionTitle = Platform.pick(
    mac: Font.system(size: introductionTitleSize, weight: .semibold),
    mobile: Font.title.bold()
  )
  static let introductionTitleTracking = Platform.pick(mac: introductionTitleSize * -0.012, mobile: 0)
  /// The welcome's line, a step larger than a page's on the Mac, and what is added between its rows.
  static let introductionWelcomeLine = Platform.pick(mac: Font.system(size: 15), mobile: Font.body)
  static let introductionWelcomeLeading: CGFloat = Platform.pick(mac: 4, mobile: 0)
  /// The words under the main button that are a button too.
  static let introductionQuiet = body
  /// Back's symbol.
  static let introductionBack = Platform.pick(
    mac: Font.system(size: 13, weight: .medium),
    mobile: Font.title3.weight(.medium)
  )

  private static let introductionWelcomeSize: CGFloat = 32
  private static let introductionTitleSize: CGFloat = 24
}
