import AppKit
import EchoFront
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoApp

@MainActor
struct PictureViewPaletteTests {
  @Test("while the picture takes the keys, ⌃⌘K opens the palette once and goes nowhere, and ⌘K goes to the Mac")
  func controlling() throws {
    let picture = PictureView(events: .none, shortcut: { .standard }, window: { nil })
    let keys = Recorder<Key>()
    var opened = 0
    picture.onKey = { key, _ in keys.record(key) }
    picture.onPalette = { opened += 1 }
    picture.isTakingInput = true
    #expect(picture.performKeyEquivalent(with: try Self.k([.control, .command], isARepeat: false)))
    #expect(picture.performKeyEquivalent(with: try Self.k([.control, .command], isARepeat: true)))
    #expect(opened == 1)
    #expect(keys.all.isEmpty)
    #expect(picture.performKeyEquivalent(with: try Self.k(.command, isARepeat: false)))
    #expect(keys.all == [try #require(Key(code: KeyCode.k, down: true, modifiers: .command))])
    #expect(opened == 1)
  }

  @Test("while watching, ⌃⌘K and ⌘K are left to the menu, which opens the palette")
  func watching() throws {
    let picture = PictureView(events: .none, shortcut: { .standard }, window: { nil })
    var opened = 0
    picture.onPalette = { opened += 1 }
    #expect(!picture.performKeyEquivalent(with: try Self.k([.control, .command], isARepeat: false)))
    #expect(!picture.performKeyEquivalent(with: try Self.k(.command, isARepeat: false)))
    #expect(opened == 0)
  }

  // K pressed with `modifiers`.
  private static func k(_ modifiers: NSEvent.ModifierFlags, isARepeat: Bool) throws -> NSEvent {
    try #require(
      NSEvent.keyEvent(
        with: .keyDown,
        location: .zero,
        modifierFlags: modifiers,
        timestamp: .zero,
        windowNumber: .zero,
        context: nil,
        characters: modifiers.contains(.control) ? "\u{0B}" : "k",
        charactersIgnoringModifiers: "k",
        isARepeat: isARepeat,
        keyCode: KeyCode.k
      )
    )
  }
}
