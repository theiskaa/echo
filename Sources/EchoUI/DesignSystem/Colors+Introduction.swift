import SwiftUI

extension Colors {
  /// A card in the middle of an introduction page, with no edge: a step off the Mac's page, and on iOS white, or a
  /// clear step above the page's dark.
  static let introductionCard = Platform.pick(
    mac: fillSoft,
    mobile: adaptive(light: .white, dark: PlatformColor(hex: 0x2C2C2E))
  )
  /// The words under the main button: in ink, as they are quiet by having no face.
  static let introductionQuiet = label
  /// Back's face where it isn't glass: on the Mac, and on iOS with Reduce Transparency on.
  static let introductionBack = Platform.pick(mac: fill, mobile: introductionCard)
  /// Under the tick on the tile of what is done.
  static let introductionDone = live.opacity(0.16)
  /// A step's mark at the page's foot, but for the present one's.
  static let introductionStep = tertiaryLabel
}
