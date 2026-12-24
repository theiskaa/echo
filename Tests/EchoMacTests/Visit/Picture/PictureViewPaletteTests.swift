import AppKit
import EchoFront
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoMac
@testable import EchoUI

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
    #expect(picture.performKeyEquivalent(with: try NSEvent.paletteKey([.control, .command], isARepeat: false)))
    #expect(picture.performKeyEquivalent(with: try NSEvent.paletteKey([.control, .command], isARepeat: true)))
    #expect(opened == 1)
    #expect(keys.all.isEmpty)
    #expect(picture.performKeyEquivalent(with: try NSEvent.paletteKey(.command, isARepeat: false)))
    #expect(keys.all == [try #require(Key(code: KeyCode.k, down: true, modifiers: .command))])
    #expect(opened == 1)
  }

  @Test("with Control chosen ⌘W closes nothing over a pause or in a window changing Space, and ⌃⌘K opens Actions")
  func paused() throws {
    let picture = PictureView(events: .none, shortcut: { .standard }, window: { nil })
    let routing = PaneInput(
      picture: picture,
      preferences: Preferences(PreferenceStore.inMemory()),
      window: { nil },
      onToggle: {},
      controlChanged: {},
      heldFlags: { _ in [] }
    )
    var opened = 0
    picture.onPalette = { opened += 1 }
    let close = try NSEvent.stroke(13, "w", flags: .command)
    routing.route(PreviewStates.paused, covered: false)
    #expect(picture.performKeyEquivalent(with: close))
    #expect(picture.performKeyEquivalent(with: try NSEvent.paletteKey([.control, .command], isARepeat: false)))
    #expect(opened == 1)
    routing.route(PreviewStates.paused, covered: true)
    #expect(picture.performKeyEquivalent(with: close))
    routing.echoIsOver = { true }
    #expect(!picture.performKeyEquivalent(with: close))
  }

  @Test("while watching, ⌃⌘K and ⌘K are left to the menu, which opens the palette")
  func watching() throws {
    let picture = PictureView(events: .none, shortcut: { .standard }, window: { nil })
    var opened = 0
    picture.onPalette = { opened += 1 }
    #expect(!picture.performKeyEquivalent(with: try NSEvent.paletteKey([.control, .command], isARepeat: false)))
    #expect(!picture.performKeyEquivalent(with: try NSEvent.paletteKey(.command, isARepeat: false)))
    #expect(opened == 0)
  }

  // K pressed with `modifiers`.
}
