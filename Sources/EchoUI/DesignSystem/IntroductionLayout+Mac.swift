import SwiftUI

extension IntroductionLayout {
  /// The box the Mac's pages stand in, in the middle of their window: a larger window only grows the ground round it.
  /// It is as low as leaves the words under the main button clear of the step marks at the window's foot.
  static let box = CGSize(width: 624, height: 656)
  /// Its measures. In a window of the first size, 1120 by 728, the box is 36 down.
  static let mac = IntroductionMeasures(
    welcome: IntroductionMeasures.Mark(middle: 200, scale: 112 / EchoLayout.box.width),
    small: IntroductionMeasures.Mark(middle: 59.5, scale: 40 / EchoLayout.box.width),
    welcomeTitle: 282,
    welcomeLine: 7,
    title: 102,
    line: 8,
    middle: 214,
    side: 32,
    foot: 38,
    back: 0
  )
  /// In a window lower than the box, which has no room for the small mark: a page's title, its middle, and from the
  /// window's foot to the buttons. They stand high enough that in the smallest window, 360 high, the Use page's second
  /// choice shows its title over the button, so a person knows there is one.
  static let macLowTitle: CGFloat = 32
  static let macLowMiddle: CGFloat = 116
  static let macLowFoot = Spacing.m
  /// The main button's width, whatever its words.
  static let macMain: CGFloat = 240
  /// The welcome's line at its widest.
  static let macWelcomeWords: CGFloat = 420
}
