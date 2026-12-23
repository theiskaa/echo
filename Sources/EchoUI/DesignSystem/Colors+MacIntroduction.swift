import SwiftUI

extension Colors {
  /// Words in the middle of the introduction's pages on the Mac that are a button: the accent, and in dark a lighter
  /// one, as the accent alone on a dark card's capsule is hard to read.
  static let introductionLink = adaptive(
    light: .controlAccentColor,
    dark: PlatformColor(Color.accentColor.mix(with: .white, by: IntroductionLayout.linkLight, in: .device))
  )
}
