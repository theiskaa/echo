import AppKit
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoHost
@testable import EchoLink

/// The poster at a locked screen, its events caught before they reach an event tap: the password a viewer the person
/// here let unlock this Mac typed for this account's own lock screen, to the HID tap, and nothing else from it.
@MainActor
final class InputPosterLockScreenTests {
  private let pasteboard = NSPasteboard(name: NSPasteboard.Name("dev.theiskaa.echo.tests.\(UUID())"))
  private let events = Recorder<String>()
  // Whether this account's own lock screen is in front, as last set: until a test says otherwise, it is.
  private let lockScreen = Recorder<Bool>()

  // Each test runs on its own instance: the pasteboard goes with it, even when a check fails partway.
  isolated deinit {
    pasteboard.releaseGlobally()
  }

  @Test("a password goes to the lock screen as the keys that type it, ⇧ around a capital, then Return")
  func passwordAsKeysThenReturn() async throws {
    try await InputPoster.exercise(poster()) { poster in
      poster.layout(LayoutTable(layout: LayoutMaps(plain: [0: "a"], shift: [0: "A"])))
      poster.lock(true)
      poster.unlocks(true)
      poster.post(.unlock(try #require(UnlockText("aA"))))
      await poster.settled()
      #expect(events.all == ["0 down", "0 up", "56 down", "0 down shift", "0 up shift", "56 up", "36 down", "36 up"])
    }
  }

  @Test("at the lock screen keys, text, clicks and what was copied never go, even from a viewer that may unlock it")
  func nothingButThePassword() async throws {
    try await InputPoster.exercise(poster()) { poster in
      poster.lock(true)
      poster.unlocks(true)
      for down in [true, false] {
        poster.post(.key(try #require(Key(code: 36, down: down, modifiers: []))))
      }
      poster.post(.text(try #require(TypedText("a"))))
      poster.post(.click(try #require(Click(button: Click.primary, down: true, count: 1, x: 1, y: 1))))
      poster.post(.clipboard(try #require(ClipboardText("copied"))))
      await poster.settled()
      #expect(events.all.isEmpty)
      #expect(pasteboard.string(forType: .string) == nil)
    }
  }

  @Test("a password goes nowhere once the door closed, the lock screen went, or the session ended, even queued before")
  func passwordDroppedWhenClosed() async throws {
    let poster = try poster()
    poster.lock(true)
    poster.unlocks(true)
    poster.post(.unlock(try #require(UnlockText("a"))))
    poster.cut()
    async let working: Void = poster.work()
    await poster.settled()
    poster.unlocks(false)
    poster.post(.unlock(try #require(UnlockText("a"))))
    await poster.settled()
    poster.unlocks(true)
    lockScreen.record(false)
    poster.post(.unlock(try #require(UnlockText("a"))))
    await poster.settled()
    #expect(events.all.isEmpty)
    poster.finish()
    await working
  }

  @Test("a password that came while the door was shut, or before it shut and opened again, is never typed")
  func passwordOnlyUnderItsLeave() async throws {
    let poster = try poster()
    poster.lock(true)
    poster.post(.unlock(try #require(UnlockText("a"))))
    poster.unlocks(true)
    poster.post(.unlock(try #require(UnlockText("b"))))
    poster.unlocks(false)
    poster.unlocks(true)
    async let working: Void = poster.work()
    await poster.settled()
    #expect(events.all.isEmpty)
    poster.finish()
    await working
  }

  @Test(
    "a password stops as the lock screen goes, so nothing after lands on the Mac unlocked, and what it pressed comes up"
  )
  func passwordStopsAtUnlock() async throws {
    let events = events
    let lockScreen = lockScreen
    let poster = try poster {
      events.record(Self.described($0))
      lockScreen.record(false)
    }
    async let working: Void = poster.work()
    poster.layout(LayoutTable(layout: LayoutMaps(plain: [0: "a"], shift: [:])))
    poster.lock(true)
    poster.unlocks(true)
    poster.post(.unlock(try #require(UnlockText("aa"))))
    await poster.settled()
    #expect(events.all == ["0 down", "0 up"])
    poster.finish()
    await working
  }

  @Test("a capital cut off between its ⇧ and its key lets go of ⇧ alone, and no key coming up carries the password")
  func capitalCutLetsGoOfShiftAlone() async throws {
    let events = events
    let lockScreen = lockScreen
    let poster = try poster {
      events.record(Self.described($0))
      lockScreen.record(false)
    }
    async let working: Void = poster.work()
    poster.layout(LayoutTable(layout: LayoutMaps(plain: [0: "a"], shift: [0: "A"])))
    poster.lock(true)
    poster.unlocks(true)
    poster.post(.unlock(try #require(UnlockText("A"))))
    await poster.settled()
    #expect(events.all == ["56 down", "56 up"])
    lockScreen.record(true)
    let carried = Recorder<(down: Bool, text: Bool)>()
    let full = try self.poster { carried.record(($0.type == .keyDown, Self.carriesText($0))) }
    async let fullWorking: Void = full.work()
    full.layout(LayoutTable(layout: LayoutMaps(plain: [0: "a"], shift: [0: "A"])))
    full.lock(true)
    full.unlocks(true)
    full.post(.unlock(try #require(UnlockText("aA€"))))
    await full.settled()
    #expect(carried.all.filter { $0.down && $0.text }.count == 3)
    #expect(!carried.all.contains { !$0.down && $0.text })
    poster.finish()
    full.finish()
    await working
    await fullWorking
  }

  @Test(
    "a password cut off as its session ends or its viewer lets go takes back what it typed while the lock screen stays, and sends no Return",
    arguments: [false, true]
  )
  func cutPasswordTakenBack(letsGo: Bool) async throws {
    let events = events
    let held = Recorder<InputPoster>()
    let poster = try poster {
      events.record(Self.described($0))
      guard events.all.count == 2 else {
        return
      }
      if letsGo {
        held.last?.post(.letGo(LetGo()))
      } else {
        held.last?.cut()
      }
    }
    held.record(poster)
    async let working: Void = poster.work()
    poster.layout(LayoutTable(layout: LayoutMaps(plain: [0: "a"], shift: [:])))
    poster.lock(true)
    poster.unlocks(true)
    poster.post(.unlock(try #require(UnlockText("aa"))))
    await poster.settled()
    #expect(events.all == ["0 down", "0 up", "51 down", "51 up"])
    poster.finish()
    await working
  }

  private func poster(atLockScreen send: (@Sendable (CGEvent) -> Void)? = nil) throws -> InputPoster {
    let events = events
    let lockScreen = lockScreen
    let poster = InputPoster(
      clipboard: Clipboard(pasteboard) { .ask },
      opening: SystemOpening { _ in false },
      shortcuts: ShortcutList { nil },
      refused: { _ in },
      dropping: { _, _, _ in .notPosted },
      send: { _ in events.record("session tap") },
      sendAtLockScreen: send ?? { events.record(Self.described($0)) },
      atLockScreen: { lockScreen.all.last ?? true }
    )
    return try #require(poster)
  }

  // Whether an event carries a character of its own, as a press at the lock screen does.
  private nonisolated static func carriesText(_ event: CGEvent) -> Bool {
    var length = 0
    var units = [UniChar](repeating: 0, count: 4)
    event.keyboardGetUnicodeString(maxStringLength: units.count, actualStringLength: &length, unicodeString: &units)
    return length > 0
  }

  private nonisolated static func described(_ event: CGEvent) -> String {
    let code = event.getIntegerValueField(.keyboardEventKeycode)
    // ⇧ itself goes as a change of the flags, down while they hold it.
    let down = event.type == .flagsChanged ? event.flags.contains(.maskShift) : event.type == .keyDown
    let shift = event.flags.contains(.maskShift) && event.type != .flagsChanged ? " shift" : ""
    return "\(code) \(down ? "down" : "up")\(shift)"
  }
}
