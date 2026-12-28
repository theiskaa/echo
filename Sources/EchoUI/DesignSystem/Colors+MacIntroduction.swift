import SwiftUI

extension Colors {
  /// "Allowed" and "Paired" at a row's end: the green of what is ``live``, darker in light, where that alone on a card
  /// is hard to read.
  static let introductionDoneWord = adaptive(
    light: PlatformColor(live.mix(with: .black, by: IntroductionLayout.doneDark, in: .device)),
    dark: PlatformColor(live)
  )
}
