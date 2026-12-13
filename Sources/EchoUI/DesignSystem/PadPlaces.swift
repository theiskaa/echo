import SwiftUI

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

  /// The places on a pad.
  ///
  /// - Parameters:
  ///   - pad: The pad's frame.
  ///   - leftHanded: Whether the corner stands on its left.
  public init(pad: CGRect, leftHanded: Bool) {
    let scale = pad.width >= TouchLayout.padWide ? TouchLayout.padPlacesWide : 1
    let size = TouchLayout.padCornerPlace
    let cornerWidth = min(size.width * scale, pad.width)
    let cornerHeight = min(size.height * scale, pad.height)
    self.leftHanded = leftHanded
    corner = CGRect(
      x: leftHanded ? pad.minX : pad.maxX - cornerWidth,
      y: pad.maxY - cornerHeight,
      width: cornerWidth,
      height: cornerHeight
    )
  }

  /// What a touch that starts at a point is for: the corner's inside its arc, as drawn, or the pad's, as for any point
  /// outside it, its rectangle's far side from the pad's corner too.
  ///
  /// - Parameter point: Where it starts, in the pad's room.
  /// - Returns: Its place.
  public func place(of point: CGPoint) -> Place {
    guard corner.contains(point), corner.width > 0, corner.height > 0 else {
      return .pad
    }
    let across = (point.x - (leftHanded ? corner.minX : corner.maxX)) / corner.width
    let up = (point.y - corner.maxY) / corner.height
    return across * across + up * up <= 1 ? .corner : .pad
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
