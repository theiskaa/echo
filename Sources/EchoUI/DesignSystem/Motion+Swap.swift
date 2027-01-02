import SwiftUI

extension Motion {
  /// How long what gives way to the next in its place takes to go, as where a Mac stands in the bar over a visit or
  /// the bar's mode symbol as the visit switches between watching and controlling, in seconds.
  static let swapOut = 0.12
  /// How long the next takes to come once what it replaces is gone, in seconds: the two within the mode's spring.
  static let swapIn = 0.18
  /// How small a symbol swapped for another goes as it leaves and starts as it comes, as the system's replace does.
  static let swapScale = 0.5
  /// What gives way going, before the next is seen.
  static let swapGoing = eased(swapOut)
  /// The next coming once what it replaces is gone.
  static var swapComing: Animation {
    let coming = eased(swapIn)
    return coming.delay(swapOut)
  }
  /// The next coming on glass or ground it shares with what it replaces, as that is half gone: by then little of the
  /// old is left to be seen through, and the card never stands empty. Set by eye on film.
  static var swapMeets: Animation {
    let coming = eased(swapIn)
    return coming.delay(swapOut / 2)
  }

  /// What stays where it is, out of sight while something else stands there, as the strip of typed text while the
  /// person talks: going first, and coming back once that is gone.
  ///
  /// - Parameter goes: Whether it goes now.
  /// - Returns: The animation.
  static func givesWay(_ goes: Bool) -> Animation {
    goes ? swapGoing : swapComing
  }

  /// Words giving way to others in their place: the old fade out first and the new fade in once they are gone, so the
  /// two are never drawn over each other and the wider never shows past the narrower. With Reduce Motion the two fade
  /// across each other at once, so the place is never empty.
  ///
  /// - Parameter still: Whether Reduce Motion is on.
  /// - Returns: The transition.
  @MainActor static func wordsSwap(still: Bool) -> some Transition {
    AsymmetricTransition(
      insertion: OpacityTransition()
        .animation(still ? reduced : swapComing),
      removal: OpacityTransition()
        .animation(still ? reduced : swapGoing)
    )
  }

  /// A card's whole content giving way to another's on the same ground: the new starts to come as the old is half gone,
  /// so the card never stands empty, as it would for a moment with ``wordsSwap(still:)``. With Reduce Motion the two
  /// fade across each other at once.
  ///
  /// - Parameter still: Whether Reduce Motion is on.
  /// - Returns: The transition.
  @MainActor static func cardSwap(still: Bool) -> some Transition {
    AsymmetricTransition(
      insertion: OpacityTransition()
        .animation(still ? reduced : swapMeets),
      removal: OpacityTransition()
        .animation(still ? reduced : swapGoing)
    )
  }

  /// A card's content giving way to another's as ``cardSwap(still:)`` has it, where something between them moves into
  /// the old one's place: with Reduce Motion that stands there at once, so the old is gone at once, and only the new
  /// fades in.
  ///
  /// - Parameter still: Whether Reduce Motion is on.
  /// - Returns: The transition.
  @MainActor static func cardGives(still: Bool) -> some Transition {
    AsymmetricTransition(
      insertion: OpacityTransition()
        .animation(still ? reduced : swapMeets),
      removal: OpacityTransition()
        .animation(still ? nil : swapGoing)
    )
  }

  /// A symbol giving way to another in its place, each in its own ink: the old shrinks away first and the new grows in
  /// once it is gone, in one move, so the ink never turns on its own and the two are never drawn over each other. With
  /// Reduce Motion the two only fade, across each other at once, so the place is never empty.
  ///
  /// - Parameter still: Whether Reduce Motion is on.
  /// - Returns: The transition.
  @MainActor static func symbolSwap(still: Bool) -> some Transition {
    let from = still ? 1 : swapScale
    return AsymmetricTransition(
      insertion: OpacityTransition()
        .combined(with: ScaleTransition(from))
        .animation(still ? reduced : swapComing),
      removal: OpacityTransition()
        .combined(with: ScaleTransition(from))
        .animation(still ? reduced : swapGoing)
    )
  }
}
