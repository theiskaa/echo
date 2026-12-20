import AppKit
import EchoWire

extension PointerShape {
  /// This Mac's own cursor for the shape the other Mac's pointer has, as AppKit draws it here at the pointer size set:
  /// the one the other Mac reads its pointer as, and for a window's edges and corners its resize cursor both ways.
  var cursor: NSCursor {
    switch self {
    case .arrow: .arrow
    case .iBeam: .iBeam
    case .pointingHand: .pointingHand
    case .openHand: .openHand
    case .closedHand: .closedHand
    case .crosshair: .crosshair
    case .notAllowed: .operationNotAllowed
    case .resizeLeftRight: .frameResize(position: .right, directions: .all)
    case .resizeUpDown: .frameResize(position: .top, directions: .all)
    case .resizeTopLeftBottomRight: .frameResize(position: .topLeft, directions: .all)
    case .resizeTopRightBottomLeft: .frameResize(position: .topRight, directions: .all)
    case .zoomIn: .zoomIn
    case .zoomOut: .zoomOut
    case .copy: .dragCopy
    case .link: .dragLink
    case .contextualMenu: .contextualMenu
    }
  }
}
