import CoreGraphics
import EchoWire

/// How Trackpad mode draws the Mac's pointer: each of its shapes as an SF Symbol, with the place in the symbol's box
/// that is the pointer's point, and for the copy and link pointers, which have no symbol of their own, the arrow with
/// a badge at its foot, as the Mac draws them. The closed hand, which has no symbol either, is the open hand filled.
/// The points were measured on the symbols' ink at 100 points on macOS 27: an arrow's or a finger's tip as its first
/// inked pixels, a lens's or a hand's middle as its ink's, and each lies within a point of the ink at the drawn size.
/// Pure.
nonisolated enum CursorLook {
  /// A shape as drawn.
  struct Look: Equatable {
    /// The SF Symbol's name.
    let symbol: String
    /// The pointer's point in the symbol's box, as a share of it across and down from its top left.
    let hotSpot: CGPoint
    /// The SF Symbol of a badge at the symbol's foot; nil for none.
    var badge: String?
  }

  /// Where the drawn pointer's parts stand: the symbol at the top left of a box, a badge, if any, centred on the
  /// symbol's bottom right corner, and the box as large as both.
  struct Layout: Equatable {
    /// The whole box's size, in points.
    let size: CGSize
    /// Where the badge's box stands in it, in points; nil for none.
    let badge: CGRect?
    /// The pointer's point, as a share of the whole box across and down from its top left.
    let anchor: CGPoint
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
  // The palm's middle in the hands, whose thumb leaves their box's left a little emptier than its right.
  private static let palm = CGPoint(x: 0.53, y: 0.5)
  // A symmetric shape's middle.
  private static let middle = CGPoint(x: 0.5, y: 0.5)
  private static let arrow = Look(symbol: "cursorarrow", hotSpot: arrowTip)

  /// How a shape is drawn.
  ///
  /// - Parameter shape: The Mac's pointer's shape.
  /// - Returns: Its look.
  static func look(_ shape: PointerShape) -> Look {
    switch shape {
    case .arrow: arrow
    case .copy: Look(symbol: arrow.symbol, hotSpot: arrowTip, badge: "plus.circle.fill")
    case .link: Look(symbol: arrow.symbol, hotSpot: arrowTip, badge: "arrowshape.turn.up.right.circle.fill")
    case .iBeam: Look(symbol: "character.cursor.ibeam", hotSpot: beamMiddle)
    case .pointingHand: Look(symbol: "hand.point.up.left", hotSpot: fingertip)
    case .openHand: Look(symbol: "hand.raised", hotSpot: palm)
    case .closedHand: Look(symbol: "hand.raised.fill", hotSpot: palm)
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

  /// Where a look's parts stand, its symbol and badge drawn at these sizes: the pointer's point stays on the symbol
  /// wherever the badge makes the box grow.
  ///
  /// - Parameters:
  ///   - look: The look.
  ///   - symbol: The symbol's size, in points.
  ///   - badge: The badge's size, in points; nil for none.
  /// - Returns: The layout.
  static func layout(_ look: Look, symbol: CGSize, badge: CGSize?) -> Layout {
    let point = CGPoint(x: look.hotSpot.x * symbol.width, y: look.hotSpot.y * symbol.height)
    guard let badge, look.badge != nil else {
      return Layout(size: symbol, badge: nil, anchor: look.hotSpot)
    }
    let frame = CGRect(
      x: symbol.width - badge.width / 2,
      y: symbol.height - badge.height / 2,
      width: badge.width,
      height: badge.height
    )
    let size = CGSize(width: max(symbol.width, frame.maxX), height: max(symbol.height, frame.maxY))
    return Layout(size: size, badge: frame, anchor: CGPoint(x: point.x / size.width, y: point.y / size.height))
  }
}
