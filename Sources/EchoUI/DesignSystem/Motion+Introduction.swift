import SwiftUI

/// The introduction's motion, where nothing ever jumps: one spring moves everything and one fade changes everything,
/// each from where things are now. With Reduce Motion nothing slides, rises or grows: what comes, goes or stands
/// somewhere else than before only fades (``IntroductionPlace``). No animation of the introduction's is written
/// anywhere else.
extension Motion {
  /// The spring behind every move, from page to page and inside one: no bounce.
  static let introductionSpring = Spring(duration: 0.5, bounce: 0)
  /// How long the one fade takes, in seconds.
  static let introductionFades = 0.2
  /// The one fade: a page's parts as they go and come, words and colours that change in place, and with Reduce Motion
  /// what would have moved.
  static let introductionFade = eased(introductionFades)
  /// How far a page's parts slide as one gives way to another.
  static let introductionSlide: CGFloat = Platform.pick(mac: 24, mobile: 36)
  /// How long after the title the line under it goes, and the middle, in seconds.
  static let introductionLine = 0.03
  static let introductionMiddle = 0.06
  /// How far what comes into a page rises.
  static let introductionRiseBy: CGFloat = 12
  /// How large a button is while it is held, and how it gets there and back.
  static let introductionHeld: CGFloat = 0.97
  static let introductionPress = eased(0.1)
  /// How large Back is as it comes, and as it goes.
  static let introductionBackFrom: CGFloat = 0.9

  /// Every move: the spring, or with Reduce Motion none, as whatever comes, goes or changes fades by itself.
  ///
  /// - Parameters:
  ///   - still: Whether Reduce Motion is on.
  ///   - wait: How long it waits first, in seconds.
  /// - Returns: The animation; nil for a new place at once.
  static func introductionMove(still: Bool, after wait: Double = 0) -> Animation? {
    guard !still else {
      return nil
    }
    return .spring(introductionSpring)
      .delay(wait)
  }

  /// What comes into a page whose words stay, as a row of a list: it rises into its place as it fades in, and as it
  /// goes it only fades. With Reduce Motion it only fades.
  ///
  /// - Parameter still: Whether Reduce Motion is on.
  /// - Returns: The transition.
  @MainActor static func introductionRise(still: Bool) -> some Transition {
    AsymmetricTransition(
      insertion: OpacityTransition()
        .animation(introductionFade)
        .combined(with: OffsetTransition(CGSize(width: 0, height: still ? 0 : introductionRiseBy)))
        .animation(introductionMove(still: still)),
      removal: OpacityTransition()
        .animation(introductionFade)
    )
  }

  /// One thing giving way to another in its place, as words that change (``FadingWords``), or the row that looks for a
  /// Mac to the first one found: the two fade across each other, and neither moves.
  @MainActor static var introductionSwap: some Transition {
    OpacityTransition()
      .animation(introductionFade)
  }

  /// Back coming and going: it fades and grows a little in its place. With Reduce Motion it only fades.
  ///
  /// - Parameter still: Whether Reduce Motion is on.
  /// - Returns: The transition.
  @MainActor static func introductionBack(still: Bool) -> some Transition {
    OpacityTransition()
      .combined(with: ScaleTransition(still ? 1 : introductionBackFrom))
      .animation(introductionFade)
  }
}
