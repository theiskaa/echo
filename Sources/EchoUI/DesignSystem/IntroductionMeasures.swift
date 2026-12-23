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
  /// The welcome's title, and from it to the line under it.
  var welcomeTitle: CGFloat
  var welcomeLine: CGFloat
  /// A page's title, and from it to the line under it.
  var title: CGFloat
  var line: CGFloat
  /// The page's middle, on every page the same: only words too tall for their place push it down.
  var middle: CGFloat
  /// From the room's sides.
  var side: CGFloat
  /// From the room's foot to the buttons.
  var foot: CGFloat
  /// Back, on iOS. On the Mac it stands level with the main button.
  var back: CGFloat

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
      welcomeTitle: mix(\.welcomeTitle),
      welcomeLine: mix(\.welcomeLine),
      title: mix(\.title),
      line: mix(\.line),
      middle: mix(\.middle),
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
    lowered.welcomeTitle += drop
    lowered.title += drop
    lowered.middle += drop
    return lowered
  }
}
