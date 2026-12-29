import Carbon.HIToolbox
import CoreGraphics
import EchoWire

/// Input from the viewer after which the focus is looked at a moment later, as it may move focus where no observer
/// hears it: a primary click, into the field that already has focus or a panel that never comes to the front; or Esc,
/// Tab or Return going down, a key with ⌘ or ⌃, a system action, or something opened by name. Pure.
enum FocusLook: Equatable {
  /// A primary click came up, where it was on the display: focus is newly placed if it moved or the click fell on
  /// what has focus.
  case click(x: UInt16, y: UInt16)
  /// A key, a system action or something opened: focus is newly placed only if it moved.
  case keys

  private static let moving: Set<UInt16> = [UInt16(kVK_Escape), UInt16(kVK_Tab), UInt16(kVK_Return)]

  /// The look `message` brings, if any.
  ///
  /// - Parameter message: The input posted.
  /// - Returns: The look; nil for none.
  static func after(_ message: InputMessage) -> FocusLook? {
    switch message.postedAs {
    case .click(let click) where click.button == Click.primary && !click.down:
      .click(x: click.x, y: click.y)
    case .key(let key) where key.down:
      moving.contains(key.code) || !key.modifiers.isDisjoint(with: [.command, .control]) ? .keys : nil
    case .systemAction, .open:
      .keys
    default:
      nil
    }
  }

  /// Whether focus is newly placed on the element it stays on: a click that fell inside it.
  ///
  /// - Parameters:
  ///   - element: The focused element's frame, in global points; nil when unknown.
  ///   - display: The display clicked on, in global points.
  /// - Returns: Whether it is.
  func raises(_ element: CGRect?, on display: CGRect) -> Bool {
    guard case .click(let x, let y) = self, let element, let point = PointerMap.point(x: x, y: y, on: display) else {
      return false
    }
    return element.contains(point)
  }
}
