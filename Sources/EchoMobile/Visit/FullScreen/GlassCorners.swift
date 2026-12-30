import CoreGraphics
import EchoUI

/// The glass's round corners over a picture that fills it, which cut what lies under them: moved out from under one,
/// the picture would leave black beside it, so while the pointer is there a small card in from the corner shows that
/// corner of the glass whole, a little larger. Pure.
nonisolated enum GlassCorners {
  /// One of the four.
  struct Corner: Equatable {
    /// Whether it is on the left.
    var left: Bool
    /// Whether it is at the top.
    var top: Bool
  }

  /// The corner that cuts what the pointer points at: its hot spot is nearer to the corner's curve than half the
  /// pointer, or past it.
  ///
  /// - Parameters:
  ///   - point: The hot spot, on the glass.
  ///   - glass: The glass's size.
  ///   - radius: How round its corners are; zero for square ones.
  /// - Returns: The corner; nil where the pointer shows whole.
  static func corner(cutting point: CGPoint, glass: CGSize, radius: CGFloat) -> Corner? {
    let corner = Corner(left: point.x < glass.width / 2, top: point.y < glass.height / 2)
    let across = radius - (corner.left ? point.x : glass.width - point.x)
    let down = radius - (corner.top ? point.y : glass.height - point.y)
    guard across > 0, down > 0, hypot(across, down) > radius - TouchLayout.cursor / 2 else {
      return nil
    }
    return corner
  }

  /// Where a corner's card stands on the glass.
  ///
  /// - Parameters:
  ///   - corner: The corner.
  ///   - glass: The glass's size.
  /// - Returns: Its frame.
  static func card(_ corner: Corner, glass: CGSize) -> CGRect {
    let (size, inset) = (CornerCardLook.size, CornerCardLook.inset)
    return CGRect(
      origin: CGPoint(
        x: corner.left ? inset.width : glass.width - inset.width - size.width,
        y: corner.top ? inset.height : glass.height - inset.height - size.height
      ),
      size: size
    )
  }

  /// Whether the pictures drawn now reach all of a corner its card shows.
  ///
  /// - Parameters:
  ///   - corner: The corner.
  ///   - picture: Where they stand on the glass.
  ///   - glass: The glass's size.
  /// - Returns: Whether they do.
  static func shows(_ corner: Corner, picture: CGRect, glass: CGSize) -> Bool {
    inCard(picture, corner, glass: glass)
      .insetBy(dx: -1, dy: -1)
      .contains(CGRect(origin: .zero, size: CornerCardLook.size))
  }

  /// Where something on the glass stands in a corner's card, which shows the glass from its very corner in.
  ///
  /// - Parameters:
  ///   - frame: Its frame, on the glass.
  ///   - corner: The corner.
  ///   - glass: The glass's size.
  /// - Returns: Its frame in the card.
  static func inCard(_ frame: CGRect, _ corner: Corner, glass: CGSize) -> CGRect {
    let (size, scale) = (CornerCardLook.size, CornerCardLook.scale)
    let from = CGPoint(
      x: corner.left ? .zero : glass.width - size.width / scale,
      y: corner.top ? .zero : glass.height - size.height / scale
    )
    return frame.offsetBy(dx: -from.x, dy: -from.y)
      .applying(CGAffineTransform(scaleX: scale, y: scale))
  }
}
