import Carbon.HIToolbox
import EchoWire

/// Input from the viewer after which the focus is looked at a moment later, as it may move focus where no observer
/// hears it: a primary click, into the field that already has focus or a panel that never comes to the front; or Esc,
/// Tab or Return going down, a key with ⌘ or ⌃, or a system action. Pure.
enum FocusLook: Equatable {
  /// A primary click came up: focus is newly placed whatever the look finds.
  case click
  /// A key or a system action: focus is newly placed only if it moved.
  case keys

  private static let moving: Set<UInt16> = [UInt16(kVK_Escape), UInt16(kVK_Tab), UInt16(kVK_Return)]

  /// The look `message` brings, if any.
  ///
  /// - Parameter message: The input posted.
  /// - Returns: The look; nil for none.
  static func after(_ message: InputMessage) -> FocusLook? {
    switch message {
    case .click(let click) where click.button == Click.primary && !click.down:
      .click
    case .key(let key) where key.down:
      moving.contains(key.code) || !key.modifiers.isDisjoint(with: [.command, .control]) ? .keys : nil
    case .systemAction:
      .keys
    default:
      nil
    }
  }
}
