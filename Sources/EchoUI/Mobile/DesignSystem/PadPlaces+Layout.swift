import SwiftUI

extension PadPlaces {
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
    let corner = CGRect(
      x: leftHanded ? pad.minX : pad.maxX - cornerWidth,
      y: pad.maxY - cornerHeight,
      width: cornerWidth,
      height: cornerHeight
    )
    self.init(corner: corner, leftHanded: leftHanded)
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

  /// Where the zoom's quiet buttons stand on the pad: just above the corner and by the pad's own side, where the thumb
  /// that right-clicks is, or on a pad too short for that, beside the corner at the pad's foot; under the stats'
  /// numbers either way, while those stand at the pad's top.
  ///
  /// - Parameters:
  ///   - size: The buttons' size, side by side.
  ///   - pad: The pad's frame.
  ///   - stats: Whether the stats show, which the pad holds where it has room for their numbers.
  ///   - textSize: The text's size, which the numbers follow.
  /// - Returns: Their frame; nil where the pad has no room for them beside its corner either.
  public func buttons(_ size: CGSize, on pad: CGRect, stats: Bool, at textSize: DynamicTypeSize) -> CGRect? {
    let inset = ZoomHintLook.mapInset
    let numbers = stats && PadStatsLayout.onPad(pad, brief: true, lesson: false, at: textSize)
    let top = pad.minY + (numbers ? PadStatsLayout.room(brief: true, at: textSize) : inset)
    let above = CGRect(
      x: leftHanded ? pad.minX + inset : pad.maxX - inset - size.width,
      y: corner.minY - inset - size.height,
      width: size.width,
      height: size.height
    )
    let beside = CGRect(
      x: leftHanded ? corner.maxX + inset : corner.minX - inset - size.width,
      y: pad.maxY - inset - size.height,
      width: size.width,
      height: size.height
    )
    return [above, beside].first { $0.minY >= top && $0.minX >= pad.minX + inset && $0.maxX <= pad.maxX }
  }
}
