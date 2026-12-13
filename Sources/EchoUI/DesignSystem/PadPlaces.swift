import SwiftUI

/// The Mac trackpad's own places on the pad under the picture, as a MacBook's has them: a corner at its foot whose tap
/// right-clicks at the pointer, and a strip along its side where a stroke that starts scrolls. Both stand on the side
/// of the hand that holds the device: the right, or the left with Left Hand on in Settings › Touch. The strip runs from
/// the pad's top down to the corner, so the two never overlap, and each is no larger than the pad. On a pad at least
/// ``TouchLayout/padWide`` across, as an iPad's, both are ``TouchLayout/padPlacesWide`` times larger. They are drawn
/// engraved: a groove along the strip's inner side, and an arc cut across the corner. Pure.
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
  /// Whether they stand on the pad's left.
  public let leftHanded: Bool

  /// The places on a pad.
  ///
  /// - Parameters:
  ///   - pad: The pad's frame.
  ///   - leftHanded: Whether they stand on its left.
  public init(pad: CGRect, leftHanded: Bool) {
    let scale = pad.width >= TouchLayout.padWide ? TouchLayout.padPlacesWide : 1
    let size = TouchLayout.padCornerPlace
    let cornerWidth = min(size.width * scale, pad.width)
    let cornerHeight = min(size.height * scale, pad.height)
    let stripWidth = min(TouchLayout.padStrip * scale, pad.width)
    self.leftHanded = leftHanded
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

  /// The strip's groove: a line down its inner side, from a little under the pad's top to a little over the corner.
  public var groove: (top: CGPoint, foot: CGPoint) {
    let x = leftHanded ? strip.maxX : strip.minX
    let top = strip.minY + TouchLayout.padGrooveTop
    let foot = max(top, strip.maxY - TouchLayout.padGrooveFoot)
    return (CGPoint(x: x, y: top), CGPoint(x: x, y: foot))
  }

  /// The corner's arc: a quarter of an ellipse about the pad's own corner, across the corner from the pad's foot to
  /// its side.
  public var arc: Path {
    let middle = CGPoint(x: leftHanded ? corner.minX : corner.maxX, y: corner.maxY)
    let ellipse = CGRect(
      x: middle.x - corner.width,
      y: middle.y - corner.height,
      width: corner.width * 2,
      height: corner.height * 2
    )
    var arc = Path()
    let start = CGPoint(x: leftHanded ? corner.maxX : corner.minX, y: corner.maxY)
    arc.move(to: start)
    let steps = 32
    for step in 1...steps {
      let turn = Double.pi / 2 * Double(step) / Double(steps)
      let across = ellipse.width / 2 * cos(turn)
      arc.addLine(
        to: CGPoint(x: leftHanded ? middle.x + across : middle.x - across, y: middle.y - ellipse.height / 2 * sin(turn))
      )
    }
    return arc
  }

  /// The corner inside its arc, which a tap there lights.
  public var cornerInside: Path {
    var inside = arc
    let middle = CGPoint(x: leftHanded ? corner.minX : corner.maxX, y: corner.maxY)
    inside.addLine(to: middle)
    inside.closeSubpath()
    return inside
  }

  /// Where the corner's picture of a secondary click stands, near the pad's own corner.
  public var cornerMark: CGRect {
    let size = TouchLayout.padCornerMark
    let inset = TouchLayout.padCornerMarkInset
    let x = leftHanded ? corner.minX + inset.width : corner.maxX - inset.width - size.width
    return CGRect(x: x, y: corner.maxY - inset.height - size.height, width: size.width, height: size.height)
  }
}
