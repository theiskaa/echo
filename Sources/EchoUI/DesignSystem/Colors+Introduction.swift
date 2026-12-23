import SwiftUI

extension Colors {
  /// A card in the middle of an introduction page: a group of the Mac's card, and on iOS white, or a clear step above
  /// the page's dark, with no edge.
  static let introductionCard = Platform.pick(
    mac: group,
    mobile: adaptive(light: .white, dark: PlatformColor(hex: 0x2C2C2E))
  )
  /// The words under the main button: quiet on the Mac, and on iOS, where they are as large as the button's, in ink.
  static let introductionQuiet = Platform.pick(mac: secondaryLabel, mobile: label)
  /// Back's face where it isn't glass: on the Mac, and on iOS with Reduce Transparency on.
  static let introductionBack = Platform.pick(mac: fill, mobile: introductionCard)
}
