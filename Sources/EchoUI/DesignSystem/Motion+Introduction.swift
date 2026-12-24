import SwiftUI

/// The introduction's motion, where nothing ever jumps and no words are ever seen over others: one spring moves
/// everything and one curve fades everything, each from where things are now. What goes starts at once and is gone
/// before what takes its place comes. With Reduce Motion nothing slides, rises or grows: what comes, goes or stands
/// somewhere else than before only fades (``IntroductionPlace``). No animation of the introduction's is written
/// anywhere else.
extension Motion {
  /// The spring behind every move, from page to page and inside one: no bounce.
  static let introductionSpring = Spring(duration: 0.5, bounce: 0)
  /// How long the one fade takes, in seconds.
  static let introductionFades = 0.2
  /// The one fade: colours that change in place, what comes, and with Reduce Motion what would have moved.
  static let introductionFade = eased(introductionFades)
  /// How long a page's part takes to fade as it goes, in seconds, whatever the wait of what comes: too short to be
  /// read over it.
  static let introductionLeaves = 0.15
  /// What goes while the page stays, sooner still, in seconds: a row is too faint to read before its card's edge,
  /// closing over it, gets to its words. What takes its place waits until under a tenth of it is left, and is there in
  /// the one fade's time.
  static let introductionSwapOut = 0.09
  static let introductionSwapWait = 0.08
  static let introductionSwapIn = eased(introductionFades - introductionSwapWait)
    .delay(introductionSwapWait)

  /// How far a page's parts slide as one gives way to another.
  static let introductionSlide: CGFloat = Platform.pick(mac: 24, mobile: 36)
  /// How long a page's title waits after the last page's parts began to go, in seconds: they stand in one place, and
  /// under a tenth of the old is left by then.
  static let introductionTurn = 0.13
  /// The same to and from the welcome, whose mark goes between its large place and its small one through where a page's
  /// words stand: by then it is over four fifths of the way, clear of them.
  static let introductionPass = 0.27
  /// How long the mark waits before it comes down to the welcome: a page's words, which it goes through, are faint by
  /// the time it gets to them.
  static let introductionMarkWait = 0.1
  /// How long after the title the line under it comes, and the middle, in seconds.
  static let introductionLine = 0.03
  static let introductionMiddle = 0.06

  /// How far what comes into a page rises.
  static let introductionRiseBy: CGFloat = 12
  /// How long it waits before it is seen, in seconds, as what is round it makes room: nine tenths of the room is there
  /// as it starts to show, so a card's edge never cuts its words and nothing on its way lies over them. It starts to
  /// rise a little before, to be seen rising.
  static let introductionRoom = 0.3
  static let introductionRiseWait = 0.1

  /// How large a button is while it is held.
  static let introductionHeld: CGFloat = 0.97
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
    let move = Animation.spring(introductionSpring)
    // A wait of nothing is still one: turned round as it set out, the mark went on its old way 0.15 s more.
    return wait > 0 ? move.delay(wait) : move
  }

  /// A page's part fading as it comes, the one fade after its wait, or as it goes, sooner and with none.
  ///
  /// - Parameters:
  ///   - comes: Whether it comes.
  ///   - wait: How long what comes waits first, in seconds.
  /// - Returns: The animation.
  static func introductionPart(comes: Bool, after wait: Double) -> Animation {
    comes ? introductionFade.delay(wait) : eased(introductionLeaves)
  }

  /// What comes into a page whose words stay, as a row of a list: it rises into its place as it fades in, once there
  /// is room for it, and as it goes it only fades. With Reduce Motion, where the room is there at once, it only fades.
  ///
  /// - Parameters:
  ///   - still: Whether Reduce Motion is on.
  ///   - wait: How long it waits before it is seen, in seconds: until there is room, or, where nothing makes any,
  ///     until what stood in its place is faint.
  /// - Returns: The transition.
  @MainActor static func introductionRise(still: Bool, after wait: Double = introductionRoom) -> some Transition {
    IntroductionFading(
      comes: introductionPart(comes: true, after: still ? introductionTurn : wait),
      goes: eased(introductionSwapOut)
    )
    .combined(
      with: AsymmetricTransition(
        insertion: OffsetTransition(CGSize(width: 0, height: still ? 0 : introductionRiseBy))
          .animation(introductionMove(still: still, after: min(wait, introductionRiseWait))),
        removal: IdentityTransition()
      )
    )
  }

  /// One thing giving way to another in its place, as words that change (``FadingWords``), or the row that looks for a
  /// Mac to the first one found: the old fades out, then the new fades in, and neither moves.
  @MainActor static var introductionSwap: some Transition {
    IntroductionFading(comes: introductionSwapIn, goes: eased(introductionSwapOut))
  }

  /// Back coming and going: it fades and grows a little in its place. With Reduce Motion it only fades.
  ///
  /// - Parameter still: Whether Reduce Motion is on.
  /// - Returns: The transition.
  @MainActor static func introductionBack(still: Bool) -> some Transition {
    let grows = OpacityTransition()
      .combined(with: ScaleTransition(still ? 1 : introductionBackFrom))
    return AsymmetricTransition(
      insertion: grows.animation(introductionPart(comes: true, after: 0)),
      removal: grows.animation(introductionPart(comes: false, after: 0))
    )
  }
}
