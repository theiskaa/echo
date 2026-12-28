import SwiftUI

/// Where the arrows' dial stands while a finger holds their joystick, and how big it is: the point it is pinned to, in
/// the row's space, and the side of the dial that point holds (``KeyRowLayout/dialPlace(over:row:above:onRail:)``).
struct DialPlace: Equatable {
  /// Its width and height.
  let side: CGFloat
  /// The side of the dial at ``point``.
  let alignment: Alignment
  /// Where it is pinned, in the row's space.
  let point: CGPoint
}
