import CoreGraphics
import Foundation

/// The Mac trackpad's own place on the pad under the picture: a corner at its foot whose tap right-clicks at the
/// pointer, as a MacBook's. It stands on the side of the hand that holds the device: the right, or the left with Left
/// Hand on in Settings › Touch, and is no larger than the pad. On a pad at least ``TouchLayout/padWide`` across, as an
/// iPad's, it is ``TouchLayout/padPlacesWide`` times larger. It is drawn engraved, an arc cut across the corner. Pure.
public struct PadPlaces: Equatable, Sendable {
  /// What a touch that starts at a point of the pad is for.
  public enum Place: Equatable, Sendable {
    /// The corner: a tap there right-clicks.
    case corner
    /// The rest of the pad: the pointer, as anywhere else.
    case pad
  }

  /// The corner, in the pad's room.
  public let corner: CGRect
  /// Whether it stands on the pad's left.
  public let leftHanded: Bool

  /// Creates the places from the corner.
  ///
  /// - Parameters:
  ///   - corner: The corner, in the pad's room.
  ///   - leftHanded: Whether it stands on the pad's left.
  package init(corner: CGRect, leftHanded: Bool) {
    self.corner = corner
    self.leftHanded = leftHanded
  }
}
