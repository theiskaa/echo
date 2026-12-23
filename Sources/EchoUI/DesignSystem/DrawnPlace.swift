import SwiftUI

/// Where a device stands in one of the introduction's pictures.
struct DrawnPlace: Equatable, Sendable {
  /// How wide it is.
  let width: CGFloat
  /// From the picture's leading edge to it.
  let leading: CGFloat
  /// From the picture's foot to it.
  let floor: CGFloat

  /// The same place in a picture drawn at another size.
  ///
  /// - Parameter scale: The other picture's size, in this one's.
  /// - Returns: The place there.
  func scaled(by scale: CGFloat) -> DrawnPlace {
    DrawnPlace(width: width * scale, leading: leading * scale, floor: floor * scale)
  }
}
