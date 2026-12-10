import CoreGraphics
import EchoWire

/// How Trackpad mode draws the Mac's pointer: each of its shapes as an SF Symbol, with the place in the symbol's box
/// that is the pointer's point. The copy and link cursors have no symbol and are drawn as the arrow, and the closed
/// hand, which has none either, as the open hand filled. The tips were measured as the symbols' first inked pixels at
/// 100 points on macOS 27, the lens's middle by eye; the symbols and the places are checked on the device. Pure.
nonisolated enum CursorLook {
  /// A shape as drawn.
  struct Look: Equatable {
    /// The SF Symbol's name.
    let symbol: String
    /// The pointer's point in the symbol's box, as a share of it across and down from its top left.
    let hotSpot: CGPoint
  }

  // The arrow's tip in `cursorarrow`.
  private static let arrowTip = CGPoint(x: 0.17, y: 0.09)
  // The fingertip in `hand.point.up.left`.
  private static let fingertip = CGPoint(x: 0.21, y: 0.09)
  // The I-beam's middle in `character.cursor.ibeam`, which draws it after a letter.
  private static let beamMiddle = CGPoint(x: 0.75, y: 0.5)
  // The lens's middle in the magnifying glasses.
  private static let lens = CGPoint(x: 0.42, y: 0.42)
  // The arrow's tip in `contextualmenu.and.cursorarrow`.
  private static let menuArrowTip = CGPoint(x: 0.07, y: 0.14)
  // A symmetric shape's middle.
  private static let middle = CGPoint(x: 0.5, y: 0.5)
  private static let arrow = Look(symbol: "cursorarrow", hotSpot: arrowTip)

  /// How a shape is drawn.
  ///
  /// - Parameter shape: The Mac's pointer's shape.
  /// - Returns: Its look.
  static func look(_ shape: PointerShape) -> Look {
    switch shape {
    case .arrow, .copy, .link: arrow
    case .iBeam: Look(symbol: "character.cursor.ibeam", hotSpot: beamMiddle)
    case .pointingHand: Look(symbol: "hand.point.up.left", hotSpot: fingertip)
    case .openHand: Look(symbol: "hand.raised", hotSpot: middle)
    case .closedHand: Look(symbol: "hand.raised.fill", hotSpot: middle)
    case .crosshair: Look(symbol: "plus", hotSpot: middle)
    case .notAllowed: Look(symbol: "nosign", hotSpot: middle)
    case .resizeLeftRight: Look(symbol: "arrow.left.and.right", hotSpot: middle)
    case .resizeUpDown: Look(symbol: "arrow.up.and.down", hotSpot: middle)
    case .resizeTopLeftBottomRight: Look(symbol: "arrow.up.left.and.arrow.down.right", hotSpot: middle)
    case .resizeTopRightBottomLeft: Look(symbol: "arrow.up.right.and.arrow.down.left", hotSpot: middle)
    case .zoomIn: Look(symbol: "plus.magnifyingglass", hotSpot: lens)
    case .zoomOut: Look(symbol: "minus.magnifyingglass", hotSpot: lens)
    case .contextualMenu: Look(symbol: "contextualmenu.and.cursorarrow", hotSpot: menuArrowTip)
    }
  }
}
