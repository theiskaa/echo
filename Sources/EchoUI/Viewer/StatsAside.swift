import SwiftUI

/// What stands at the picture's trailing side from some way down, as full screen's side does: the stats move in past it
/// only where they reach that far down, and else keep their place as it comes and goes.
public struct StatsAside: Equatable, Sendable {
  /// How far in it reaches, with the room the stats keep from it.
  public var width: CGFloat
  /// How far down the picture it starts.
  public var top: CGFloat

  /// Creates it.
  ///
  /// - Parameters:
  ///   - width: How far in it reaches, with the room the stats keep from it.
  ///   - top: How far down the picture it starts.
  public init(width: CGFloat, top: CGFloat) {
    self.width = width
    self.top = top
  }

  /// The same, told from further down.
  ///
  /// - Parameter y: How much further down.
  /// - Returns: It.
  func from(_ y: CGFloat) -> StatsAside {
    StatsAside(width: width, top: top - y)
  }
}
