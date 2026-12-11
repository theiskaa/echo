import EchoUI
import Testing

@testable import EchoMobile

struct KeyRowPresenterTests {
  private func cap(_ key: KeyRowKey, in state: KeyRowState) throws -> KeyRowCap {
    try #require(state.caps([key]).first)
  }

  @Test("More is the word more, filled while its tray shows, and reads whether it does")
  func moreTray() throws {
    let closed = KeyRowPresenter.state(KeyRowPresses.Shown(), isEnabled: true)
    #expect(try cap(.more, in: closed).value == "Hidden")
    #expect(try cap(.more, in: closed).face == .word("more"))
    #expect(try !cap(.more, in: closed).isOn)
    let open = KeyRowPresenter.state(KeyRowPresses.Shown(trayOpen: true), isEnabled: true)
    #expect(try cap(.more, in: open).name == "More Keys")
    #expect(try cap(.more, in: open).value == "Shown")
    #expect(try cap(.more, in: open).isOn)
    #expect(open.trayOpen)
  }

  @Test("Paste is a key like the others, its glyph on its face and its name read")
  func pasteKey() throws {
    let state = KeyRowPresenter.state(KeyRowPresses.Shown(), isEnabled: true)
    #expect(try cap(.paste, in: state).face == .symbol(KeyRowSymbols.paste))
    #expect(try cap(.paste, in: state).name == "Paste")
  }

  @Test("the tip about pasting stands over the row while the stage shows it")
  func pasteTip() {
    #expect(KeyRowPresenter.state(KeyRowPresses.Shown(), isEnabled: true).tip == nil)
    let tip = KeyRowPresenter.state(KeyRowPresses.Shown(), isEnabled: true, tip: true).tip
    #expect(tip?.words == "To paste without being asked, set Paste from Other Apps to Allow in Settings › Echo.")
    #expect(tip?.open == "Open Settings")
  }

  @Test("the row plays haptics as asked")
  func litAndHaptics() {
    let state = KeyRowPresenter.state(KeyRowPresses.Shown(), isEnabled: true, haptics: true)
    #expect(state.haptics)
    #expect(!KeyRowPresenter.state(KeyRowPresses.Shown(), isEnabled: true).haptics)
  }

  @Test("each modifier reads its latch, and is drawn with it")
  func latchValues() throws {
    let latches: [KeyRowKey: Latch] = [.control: .off, .option: .once, .command: .locked, .shift: .held]
    let state = KeyRowPresenter.state(KeyRowPresses.Shown(latches: latches), isEnabled: true)
    let values = try [KeyRowKey.control, .option, .command, .shift].map { try cap($0, in: state).value }
    #expect(values == ["Off", "On for the next key", "Locked", "Held"])
    #expect(try cap(.command, in: state).latch == .locked)
    #expect(try cap(.escape, in: state).latch == nil)
  }

  @Test("the arrow pad offers the four arrows, each by its name")
  func padArrows() throws {
    let state = KeyRowPresenter.state(KeyRowPresses.Shown(), isEnabled: true)
    let pad = try cap(.arrows, in: state)
    #expect(pad.parts.map(\.key) == [.up, .down, .left, .right])
    #expect(pad.parts.map(\.name) == ["Up Arrow", "Down Arrow", "Left Arrow", "Right Arrow"])
  }

  @Test("More holds the F-keys, then the keys above the arrows, Switch Apps, Spotlight and the Mac's system keys")
  func moreKeys() {
    let state = KeyRowPresenter.state(KeyRowPresses.Shown(), isEnabled: false)
    let functions = (1...12)
      .map(KeyRowKey.function)
    let others: [KeyRowKey] = [.forwardDelete, .home, .end, .pageUp, .pageDown, .switchApps, .spotlight]
    let system: [KeyRowKey] = [.missionControl, .appWindows, .showDesktop, .apps, .notificationCenter]
    #expect(state.more.map(\.key) == functions + others + system)
    #expect(!state.isEnabled)
  }

  @Test("the mode key shows how fingers point now, in its face and as Pointing's value")
  func modeKey() throws {
    let touch = try cap(.mode, in: KeyRowPresenter.state(KeyRowPresses.Shown(), isEnabled: true, mode: .touch))
    let trackpad = try cap(.mode, in: KeyRowPresenter.state(KeyRowPresses.Shown(), isEnabled: true, mode: .trackpad))
    #expect(touch.name == "Pointing")
    #expect([touch.value, trackpad.value] == ["Touch", "Trackpad"])
    #expect(touch.face != trackpad.face)
  }

  @Test("the mode key says what tapping it does")
  func modeKeyHint() throws {
    #expect(try cap(.mode, in: KeyRowPresenter.state(KeyRowPresses.Shown(), isEnabled: true)).hint != nil)
  }

  @Test("Mission Control, App Windows and Notification Center say the gesture that does the same")
  func systemKeyHints() throws {
    let state = KeyRowPresenter.state(KeyRowPresses.Shown(), isEnabled: true)
    let hinted = try [KeyRowKey.missionControl, .appWindows, .notificationCenter]
      .map { try cap($0, in: state).hint }
    let gestures = [
      "Or swipe up with three fingers", "Or swipe down with three fingers",
      "Or swipe in from the right edge with two fingers",
    ]
    #expect(hinted == gestures)
  }
}
