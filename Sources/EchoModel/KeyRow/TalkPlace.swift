import CoreGraphics

/// Where the card of what the person says stands in full screen, and how large, as they last left it: its place as
/// shares of the way it can go, so it stands as well on another screen, or the same one turned or folded.
public struct TalkPlace: Codable, Equatable, Sendable {
  /// How far across, from 0 at the leading edge to 1 at the trailing one.
  public var x: CGFloat
  /// How far down, from 0 at the top to 1 at the foot.
  public var y: CGFloat
  /// How wide the person made it, in points; nil until they do.
  public var width: CGFloat?
  /// How tall they made it, in points; nil until they do.
  public var height: CGFloat?

  /// Creates the place: in the middle of the foot unless said.
  ///
  /// - Parameters:
  ///   - x: How far across.
  ///   - y: How far down.
  ///   - width: How wide the person made it.
  ///   - height: How tall they made it.
  public init(x: CGFloat = 0.5, y: CGFloat = 1, width: CGFloat? = nil, height: CGFloat? = nil) {
    self.x = x
    self.y = y
    self.width = width
    self.height = height
  }

  /// Whether it is nearer the top than the foot.
  public var isHigh: Bool {
    y < 0.5
  }

  /// The same at the other end: the foot from the upper half, the top from the lower.
  public var across: TalkPlace {
    TalkPlace(x: x, y: isHigh ? 1 : 0, width: width, height: height)
  }
}
