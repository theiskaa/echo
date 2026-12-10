import EchoFront
import EchoTestSupport
import Foundation
import Testing

@testable import EchoMobile

@MainActor
struct MobilePreferencesTests {
  @Test("the preferences keep the visit left across launches, and forget it once it is let go")
  func keepsLeft() throws {
    let suite = try TestDefaults()
    let defaults = suite.defaults
    let visit = StageLeft(
      choiceID: "studio.local",
      scale: .actual,
      at: Date(timeIntervalSinceReferenceDate: 786_000_000)
    )
    MobilePreferences(defaults).left = visit
    #expect(MobilePreferences(defaults).left == visit)
    MobilePreferences(defaults).left = nil
    #expect(MobilePreferences(defaults).left == nil)
  }

  @Test("the control shortcut is ⌃⌘` and ⌥Tab is remapped until the person changes them, and both are kept")
  func keepsKeys() throws {
    let suite = try TestDefaults()
    let defaults = suite.defaults
    let first = MobilePreferences(defaults)
    #expect(first.controlShortcut == .mobileStandard)
    #expect(first.remaps)
    let picked = ControlShortcut(keyCode: KeyCode.c, character: "c", modifiers: [.control, .option])
    first.controlShortcut = picked
    first.remaps = false
    first.switchHints = 2
    let again = MobilePreferences(defaults)
    #expect(again.controlShortcut == picked)
    #expect(!again.remaps)
    #expect(again.switchHints == 2)
  }

  @Test("a kept shortcut that iPadOS keeps reads as ⌃⌘`")
  func refusedReadsAsStandard() throws {
    let suite = try TestDefaults()
    let defaults = suite.defaults
    MobilePreferences(defaults).controlShortcut = ControlShortcut(
      keyCode: KeyCode.tab,
      character: "\t",
      modifiers: .command
    )
    #expect(MobilePreferences(defaults).controlShortcut == .mobileStandard)
  }
}
