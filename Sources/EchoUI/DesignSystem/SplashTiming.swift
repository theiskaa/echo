import SwiftUI

/// When each part of the splash happens, in seconds since it began.
enum SplashTiming {
  /// The disc comes in, from half its size, seen at once.
  static let begin = 0.06
  static let seenFor = 0.09
  static let popFrom = 0.5
  static let pop = Spring(duration: 0.34, bounce: 0.3)
  /// The ring comes out from behind it.
  static let part = 0.36
  static let slide = Spring(duration: 0.46, bounce: 0.2)
  /// The ring fills, as Echo's mark does when someone is there.
  static let fill = 0.80
  static let fillFor = 0.14
  /// The mark draws in a little, as before a jump.
  static let gather = 0.85
  static let gatherFor = 0.17
  static let gathered = 0.9
  /// The page is laid out under it and holds still from here on.
  static let ready = 0.90
  /// The ring opens.
  static let open = 1.02
  static let openFor = 0.46
  static let openCurve = 1.25
  static let emptiedBy = 0.3
  static let ringFades = 0.75
  static let fadesFrom = 0.35
  /// The disc goes to its place.
  static let flyAfter = 0.02
  static let flyFor = 0.42
  static let arriveAfter = 0.4
  static let arriveFor = 0.16
  static let inkFrom = 0.3
  /// With no place to go it fades where it is.
  static let leaveFor = 0.3
  /// It is all over: with the disc's place near, and with it far out.
  static let end = 1.54
  static let endRiding = 1.60
  /// A press takes it straight to here.
  static let hurried = 0.96
  /// How long the page shows before it takes a press.
  static let settles = 0.4
  /// Reduce Motion: the mark stands, then the ground fades.
  static let calmHold = 0.7
  static let calmFade = 0.3

  /// When the page begins to show: the ring opens, or under Reduce Motion the ground begins to fade.
  static func opens(calm: Bool) -> Double {
    calm ? calmHold : open
  }

  /// From when a press goes to the page: once it has shown for as long as a foot takes to settle
  /// (``ViewerLayout/footSettles``, 0.4 s), so a press meant to hurry the splash never lands on what it hasn't shown.
  static func letsThrough(calm: Bool) -> Double {
    opens(calm: calm) + settles
  }

  /// Where a press takes it.
  static func hurries(calm: Bool) -> Double {
    calm ? calmHold : hurried
  }

  /// When the disc is in its place.
  static func lands(rides: Bool) -> Double {
    rides ? open + arriveAfter + arriveFor : open + flyAfter + flyFor
  }

  /// When it is all over.
  static func ends(rides: Bool, calm: Bool = false) -> Double {
    guard !calm else {
      return calmHold + calmFade
    }
    return rides ? endRiding : end
  }

  /// How much of it shows at a moment: all of it, but under Reduce Motion less and less once the mark has stood.
  static func shows(at time: Double, calm: Bool) -> Double {
    calm ? min(1, max(0, 1 - (time - calmHold) / calmFade)) : 1
  }
}
