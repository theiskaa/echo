import SwiftUI

/// The two halves of the picture's room where a fold runs across it, as on a Duo half open on a table: the picture
/// stands in the one above the fold, as on a laptop's screen, and the keys row and the trackpad in the one below it, as
/// on its desk. Neither of the two stands on the crease.
public struct FoldHalves: Equatable, Sendable {
  /// How tall the half above the fold is, from the room's top: all the picture ever takes, at Fit or past it.
  public var screen: CGFloat
  /// Where the trackpad starts below the fold, as a height in the room: under the keys row where that stands there.
  public var desk: CGFloat

  /// Creates the halves.
  ///
  /// - Parameters:
  ///   - screen: How tall the half above the fold is.
  ///   - desk: Where the trackpad starts below the fold.
  public init(screen: CGFloat, desk: CGFloat) {
    self.screen = screen
    self.desk = desk
  }

  /// Between the picture and the trackpad, from the one's foot to the other's top: the crease, and the keys row where
  /// it stands under it. A touch there is on neither.
  public var between: Range<CGFloat> {
    screen..<max(screen, desk)
  }
}
