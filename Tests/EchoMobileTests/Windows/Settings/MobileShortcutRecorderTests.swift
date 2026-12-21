import EchoFront
import EchoFrontTestSupport
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoMobile

@MainActor
struct MobileShortcutRecorderTests {
  private let choices = PreferenceStore.inMemory()

  // `UIKeyModifierFlags`' bits and HID usages, as UIKit gives them.
  private let control = 1 << 18
  private let option = 1 << 19
  private let command = 1 << 20
  private let c = 0x06
  private let k = 0x0E
  private let tab = 0x2B
  private let escape = 0x29
  private let period = 0x37
  private let leftCommand = 0xE3

  @Test("a shortcut typed while recording is kept, and recording stops")
  func keeps() throws {
    let (recorder, preferences) = made()
    recorder.toggle()
    #expect(recorder.began(.test(c, control | option, "c")))
    #expect(!recorder.isRecording)
    #expect(
      preferences.controlShortcut
        == ControlShortcut(keyCode: KeyCode.c, character: "c", modifiers: [.control, .option])
    )
  }

  @Test("a shortcut iPadOS keeps is refused with why, and it waits on")
  func refuses() throws {
    let (recorder, preferences) = made()
    recorder.toggle()
    _ = recorder.began(.test(tab, command, "\t"))
    let kept = ControlShortcut(keyCode: KeyCode.tab, character: "\t", modifiers: .command)
    #expect(recorder.last == .refused(kept, .systemKeeps))
    #expect(recorder.isRecording)
    #expect(preferences.controlShortcut == .standard)
  }

  @Test("⌘ on the key where K is is refused as the palette's, whatever the layout types there, and it waits on")
  func refusesThePaletteKey() throws {
    let (recorder, preferences) = made()
    recorder.toggle()
    _ = recorder.began(.test(k, command, "ø"))
    let typed = ControlShortcut(keyCode: KeyCode.k, character: "ø", modifiers: .command)
    #expect(recorder.last == .refused(typed, .echoUses))
    #expect(recorder.isRecording)
    #expect(preferences.controlShortcut == .standard)
  }

  @Test("while ⌘. goes as Esc, ⌘. stops recording as Esc alone does, the shortcut as it was")
  func commandPeriodStops() throws {
    let (recorder, preferences) = made()
    #expect(preferences.periodEscapes)
    recorder.toggle()
    _ = recorder.began(.test(leftCommand, command))
    #expect(recorder.began(.test(period, 0, MobileKeyCharacters.escape)))
    #expect(!recorder.isRecording)
    #expect(recorder.last == nil)
    #expect(preferences.controlShortcut == .standard)
  }

  @Test("with ⌘. as Esc off, ⌘., which iPadOS gives as a bare Escape, is refused as ⌘., and it waits on")
  func commandPeriodRefused() throws {
    let (recorder, preferences) = made()
    preferences.periodEscapes = false
    recorder.toggle()
    _ = recorder.began(.test(leftCommand, command))
    _ = recorder.began(.test(period, 0, MobileKeyCharacters.escape))
    let typed = ControlShortcut(keyCode: KeyCode.period, character: ".", modifiers: .command)
    #expect(recorder.last == .refused(typed, .systemKeeps))
    #expect(recorder.isRecording)
  }

  @Test("Esc alone stops recording, the shortcut as it was")
  func escapeStops() throws {
    let (recorder, preferences) = made()
    recorder.toggle()
    _ = recorder.began(.test(escape, 0, MobileKeyCharacters.escape))
    #expect(!recorder.isRecording)
    #expect(preferences.controlShortcut == .standard)
  }

  @Test("while it doesn't record it takes no press, and the way back gives ⌘/ again")
  func idleAndReset() throws {
    let (recorder, preferences) = made()
    #expect(!recorder.began(.test(c, control | option, "c")))
    preferences.controlShortcut = ControlShortcut(
      keyCode: KeyCode.c,
      character: "c",
      modifiers: [.control, .option]
    )
    recorder.reset()
    #expect(preferences.controlShortcut == .standard)
  }

  private func made() -> (MobileShortcutRecorder, MobilePreferences) {
    let preferences = MobilePreferences(choices, kind: .iPad)
    return (MobileShortcutRecorder(preferences: preferences), preferences)
  }
}
