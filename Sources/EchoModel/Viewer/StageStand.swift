import CoreGraphics
import Foundation

/// Where a visit's picture stands on its page: under the system's bar with the keys row at its foot, as on an upright
/// phone and an iPad, or at the page's whole height between two rails, one a thumb each: the keys' rail, on the side
/// the person's hand chose (Left Hand in Settings › Touch puts it on the right), and across the picture the tools'
/// rail, which holds the bar's controls and the keys' tools. The rails stand only where they give a Mac of the usual
/// shape at least ``RailLayout/gain`` times the area the bar and the row leave it, as on a phone held sideways. Each
/// keeps to the page's safe area at its side, or clear of the page's side where it has none, as wide as the other, so
/// the picture stands in the page's middle, and as tall: both end over a camera low at either side. It asks the room,
/// never the device. Pure.
public struct StageStand: Equatable, Sendable {
  /// Which side of the page the keys' rail stands on.
  public enum Side: Equatable, Sendable {
    /// The page's leading side, the tools' rail on its trailing side.
    case leading
    /// The page's trailing side, the tools' rail on its leading side.
    case trailing

    /// Which way across the glass is in from it, by sign: to the right from the leading side.
    public var inward: CGFloat {
      switch self {
      case .leading: 1
      case .trailing: -1
      }
    }

    /// The side across the page.
    public var across: Side {
      switch self {
      case .leading: .trailing
      case .trailing: .leading
      }
    }
  }

  /// Which side the keys' rail stands on.
  public let side: Side
  /// The keys' rail's frame on the page.
  public let rail: CGRect
  /// The tools' rail's frame on the page, across the picture from the keys'.
  public let tools: CGRect
  /// The picture's room on the page, between the two.
  public let picture: CGRect

  /// The room both rails stand in, from one's outer side to the other's, over the picture's.
  public var rails: CGRect {
    rail.union(tools)
  }

  /// Creates the stand.
  ///
  /// - Parameters:
  ///   - side: Which side the keys' rail stands on.
  ///   - rail: The keys' rail's frame on the page.
  ///   - tools: The tools' rail's frame on the page.
  ///   - picture: The picture's room on the page.
  package init(side: Side, rail: CGRect, tools: CGRect, picture: CGRect) {
    self.side = side
    self.rail = rail
    self.tools = tools
    self.picture = picture
  }
}
