import SwiftUI

/// Where the parts of an introduction page stand in a room, from its top unless it says otherwise. Which measures a
/// room has is ``IntroductionRoom``'s to say.
struct IntroductionMeasures: Equatable, Sendable {
  /// A place Echo's mark stands in: how far down its middle is, and how many points a hundredth of its square takes.
  struct Mark: Equatable, Sendable {
    var middle: CGFloat
    var scale: CGFloat

    /// The side of its square.
    var side: CGFloat {
      EchoLayout.square * scale
    }
  }

  /// The mark over the welcome.
  var welcome: Mark
  /// The mark over a page's title.
  var small: Mark
  /// The mark in the middle while Echo looks for Macs, and as it has found one.
  var looking: Mark
  /// The mark in the middle while a Mac is asked.
  var waiting: Mark
  /// How far a ring going out from the mark is from its middle, at the ring's own size.
  var ring: CGFloat
  /// The welcome's title, and from it to the line under it.
  var welcomeTitle: CGFloat
  var welcomeLine: CGFloat
  /// A page's title, and from it to the line under it.
  var title: CGFloat
  var line: CGFloat
  /// A page's title where the small mark over it has given way: no further up on iOS, where Back is there.
  var lifted: CGFloat
  /// From the line to the page's middle.
  var middle: CGFloat
  /// The page's middle where the mark looks for Macs over it.
  var finding: CGFloat
  /// From the room's sides.
  var side: CGFloat
  /// From the room's foot to the buttons.
  var foot: CGFloat
  /// Back, on iOS. On the Mac it stands level with the main button.
  var back: CGFloat

  /// The largest square the mark has here.
  var largestMark: CGFloat {
    max(welcome.side, waiting.side)
  }

  /// These measures on their way to others.
  ///
  /// - Parameters:
  ///   - other: The others.
  ///   - share: How far along they are, from 0 to 1.
  /// - Returns: The measures between the two.
  func mixed(with other: IntroductionMeasures, by share: CGFloat) -> IntroductionMeasures {
    func mix(_ path: KeyPath<IntroductionMeasures, CGFloat>) -> CGFloat {
      self[keyPath: path] + (other[keyPath: path] - self[keyPath: path]) * share
    }
    func mix(_ path: KeyPath<IntroductionMeasures, Mark>) -> Mark {
      Mark(middle: mix(path.appending(path: \.middle)), scale: mix(path.appending(path: \.scale)))
    }
    return IntroductionMeasures(
      welcome: mix(\.welcome),
      small: mix(\.small),
      looking: mix(\.looking),
      waiting: mix(\.waiting),
      ring: mix(\.ring),
      welcomeTitle: mix(\.welcomeTitle),
      welcomeLine: mix(\.welcomeLine),
      title: mix(\.title),
      line: mix(\.line),
      lifted: mix(\.lifted),
      middle: mix(\.middle),
      finding: mix(\.finding),
      side: mix(\.side),
      foot: mix(\.foot),
      back: mix(\.back)
    )
  }

  /// These measures with the mark, the words and the middle further down. The buttons keep their corner and the foot.
  ///
  /// - Parameter drop: How far.
  /// - Returns: The measures.
  func lowered(by drop: CGFloat) -> IntroductionMeasures {
    var lowered = self
    lowered.welcome.middle += drop
    lowered.small.middle += drop
    lowered.looking.middle += drop
    lowered.waiting.middle += drop
    lowered.welcomeTitle += drop
    lowered.title += drop
    lowered.lifted += drop
    lowered.finding += drop
    return lowered
  }
}
