import AppKit
import EchoFront
import Testing

extension NSEvent {
  static func command(_ key: String, shift: Bool, code: UInt16) throws -> NSEvent {
    try stroke(code, key, flags: shift ? [.command, .shift] : [.command])
  }

  static func paletteKey(_ modifiers: ModifierFlags, isARepeat: Bool = false) throws -> NSEvent {
    try stroke(
      KeyCode.k,
      modifiers.contains(.control) ? "\u{0B}" : "k",
      flags: modifiers,
      plain: "k",
      isARepeat: isARepeat
    )
  }

  static func stroke(
    _ code: UInt16,
    _ key: String,
    with type: EventType = .keyDown,
    flags: ModifierFlags = [],
    plain: String? = nil,
    isARepeat: Bool = false,
    window: Int = .zero,
    sourceLocation: SourceLocation = #_sourceLocation
  ) throws -> NSEvent {
    try #require(
      NSEvent.keyEvent(
        with: type,
        location: .zero,
        modifierFlags: flags,
        timestamp: .zero,
        windowNumber: window,
        context: nil,
        characters: key,
        charactersIgnoringModifiers: plain ?? key,
        isARepeat: isARepeat,
        keyCode: code
      ),
      sourceLocation: sourceLocation
    )
  }
}
