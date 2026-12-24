import SwiftUI

extension Colors {
  /// Words in the middle of the introduction's pages on the Mac that are a button: the accent, darker in light and
  /// lighter in dark, as alone it is hard to read on a card's capsule.
  static let introductionLink = adaptive(
    light: PlatformColor(Color.accentColor.mix(with: .black, by: IntroductionLayout.linkDark, in: .device)),
    dark: PlatformColor(Color.accentColor.mix(with: .white, by: IntroductionLayout.linkLight, in: .device))
  )
  /// "Allowed" and "Paired" at a row's end: the green of what is ``live``, darker in light, where that alone on a card
  /// is hard to read.
  static let introductionDoneWord = adaptive(
    light: PlatformColor(live.mix(with: .black, by: IntroductionLayout.doneDark, in: .device)),
    dark: PlatformColor(live)
  )
}
