import SwiftUI

/// The Mac trackpad's own places on the pad under the picture, as a MacBook's has them: a corner at its foot whose tap
/// right-clicks at the pointer, and a strip along its side where a stroke that starts scrolls. Both stand on the side
/// of the hand that holds the device: the right, or the left with Left Hand on in Settings › Touch. The strip runs from
/// the pad's top down to the corner, so the two never overlap, and each is no larger than the pad. Pure.
public struct PadPlaces: Equatable, Sendable {
  /// What a touch that starts at a point of the pad is for.
  public enum Place: Equatable, Sendable {
    /// The corner: a tap there right-clicks.
    case corner
    /// The strip: a stroke from there scrolls.
    case strip
    /// The rest of the pad: the pointer, as anywhere else.
    case pad
  }

  /// The corner, in the pad's room.
  public let corner: CGRect
  /// The strip, in the pad's room.
  public let strip: CGRect

  /// The places on a pad.
  ///
  /// - Parameters:
  ///   - pad: The pad's frame.
  ///   - leftHanded: Whether they stand on its left.
  public init(pad: CGRect, leftHanded: Bool) {
    let size = TouchLayout.padCornerPlace
    let cornerWidth = min(size.width, pad.width)
    let cornerHeight = min(size.height, pad.height)
    let stripWidth = min(TouchLayout.padStrip, pad.width)
    corner = CGRect(
      x: leftHanded ? pad.minX : pad.maxX - cornerWidth,
      y: pad.maxY - cornerHeight,
      width: cornerWidth,
      height: cornerHeight
    )
    strip = CGRect(
      x: leftHanded ? pad.minX : pad.maxX - stripWidth,
      y: pad.minY,
      width: stripWidth,
      height: pad.height - cornerHeight
    )
  }

  /// What a touch that starts at a point is for: the corner's, the strip's, or the pad's, as for any point outside
  /// them.
  ///
  /// - Parameter point: Where it starts, in the pad's room.
  /// - Returns: Its place.
  public func place(of point: CGPoint) -> Place {
    if corner.contains(point) {
      return .corner
    }
    return strip.contains(point) ? .strip : .pad
  }
}
