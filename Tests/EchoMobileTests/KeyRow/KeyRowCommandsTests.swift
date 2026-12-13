import CoreGraphics
import EchoFront
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

struct KeyRowCommandsTests {
  private let landing = CGPoint(x: 200, y: 20)
  // Undo's and Redo's tiles above the row.
  private let frames: [MacCommand: CGRect] = [
    .undo: CGRect(x: 0, y: -100, width: 90, height: 70),
    .redo: CGRect(x: 100, y: -100, width: 90, height: 70),
  ]

  private func key(_ code: UInt16, _ down: Bool, _ modifiers: Modifiers = []) throws -> Key {
    try #require(Key(code: code, down: down, modifiers: modifiers))
  }

  // ⌘ held from `time` and still, then the panel asked to open when it is due.
  private func opened(at time: Duration = .zero) -> (KeyRowPresses, [Key]) {
    var row = KeyRowPresses()
    _ = row.press(.command, at: time, held: [])
    row.moved(.command, to: landing)
    let keys = row.openPanel(at: time + CommandPanel.hold, held: [])
    row.panelLaidOut(frames)
    return (row, keys)
  }

  @Test("⌘ held still and alone opens the panel half a second after it landed, ⌘ coming up as it opens")
  func opens() throws {
    var row = KeyRowPresses()
    #expect(try row.press(.command, at: .seconds(1), held: []) == [key(55, true, .command)])
    row.moved(.command, to: landing)
    #expect(row.panelDue == .seconds(1) + CommandPanel.hold)
    #expect(row.openPanel(at: .seconds(1) + .milliseconds(499), held: []).isEmpty)
    #expect(row.panel == nil)
    #expect(try row.openPanel(at: .seconds(1) + CommandPanel.hold, held: []) == [key(55, false)])
    #expect(row.shown.commands == CommandPanel.standard)
    #expect(row.shown.latches[.command] == .off)
    #expect(row.modifiers.isEmpty)
  }

  @Test("a finger on the stage before the panel opens keeps ⌘ held for a ⌘-click and opens no panel")
  func stageFirst() throws {
    var row = KeyRowPresses()
    _ = row.press(.command, at: .zero, held: [])
    row.stageTouched()
    #expect(row.panelDue == nil)
    #expect(row.openPanel(at: .seconds(1), held: []).isEmpty)
    #expect(row.modifiers == .command)
    #expect(try row.lift(.command, at: .seconds(2), held: []) == [key(55, false)])
    #expect(row.shown.latches[.command] == .off)
  }

  @Test("⌘ that moved past a tap's slack opens no panel, and one that moved within it still does")
  func stillness() {
    var row = KeyRowPresses()
    _ = row.press(.command, at: .zero, held: [])
    row.moved(.command, to: landing)
    row.moved(.command, to: CGPoint(x: landing.x + StageGesture.holdSlack, y: landing.y))
    #expect(row.panelDue != nil)
    row.moved(.command, to: CGPoint(x: landing.x + StageGesture.holdSlack + 1, y: landing.y))
    #expect(row.panelDue == nil)
  }

  @Test("a quick tap on ⌘ still latches it for the next key, and no panel is due")
  func tapLatches() {
    var row = KeyRowPresses()
    _ = row.press(.command, at: .zero, held: [])
    _ = row.lift(.command, at: .milliseconds(100), held: [])
    #expect(row.shown.latches[.command] == .once)
    #expect(row.panelDue == nil)
  }

  @Test("the finger's lift on a command sends its keys alone and closes the panel")
  func liftSends() throws {
    var (row, _) = opened()
    row.moved(.command, to: CGPoint(x: 40, y: -60))
    #expect(row.shown.under == .undo)
    #expect(
      try row.lift(.command, at: .seconds(1), held: []) == [
        key(55, true, .command), key(KeyCode.z, true, .command), key(KeyCode.z, false, .command), key(55, false),
      ]
    )
    #expect(row.panel == nil)
    #expect(row.modifiers.isEmpty)
  }

  @Test("a lift on no command leaves the panel open, and a tap on one sends it")
  func letGoAndTap() throws {
    var (row, _) = opened()
    #expect(row.lift(.command, at: .seconds(1), held: []).isEmpty)
    #expect(row.cancel(.command, held: []).isEmpty)
    #expect(row.panel != nil)
    #expect(
      try row.choose(.redo, held: []) == [
        key(55, true, .command), key(56, true, [.command, .shift]), key(KeyCode.z, true, [.command, .shift]),
        key(KeyCode.z, false, [.command, .shift]), key(56, false, .command), key(55, false),
      ]
    )
    #expect(row.panel == nil)
  }

  @Test("⇧ latched never goes with a command, so Quit App is never Log Out, and the once is used up")
  func latchesStayOut() throws {
    var row = KeyRowPresses()
    _ = row.press(.shift, at: .zero, held: [])
    _ = row.lift(.shift, at: .milliseconds(100), held: [])
    row.commands = CommandPanel.catalog
    row.showPanel()
    #expect(
      try row.choose(.quitApp, held: []) == [
        key(55, true, .command), key(KeyCode.q, true, .command), key(KeyCode.q, false, .command),
        key(55, false, .shift), key(56, false),
      ]
    )
    #expect(row.shown.latches[.shift] == .off)
  }

  @Test("with ⌘ locked a command goes without pressing ⌘ again, and ⌘ stays locked")
  func commandLocked() throws {
    var row = KeyRowPresses()
    _ = row.press(.command, at: .zero, held: [])
    _ = row.lift(.command, at: .milliseconds(100), held: [])
    _ = row.press(.command, at: .milliseconds(200), held: [])
    _ = row.lift(.command, at: .milliseconds(300), held: [])
    row.showPanel()
    #expect(
      try row.choose(.copy, held: []) == [key(KeyCode.c, true, .command), key(KeyCode.c, false, .command)]
    )
    #expect(row.shown.latches[.command] == .locked)
  }

  @Test("a tap on ⌘ while the panel is open only closes it")
  func tapCloses() {
    var (row, _) = opened()
    _ = row.lift(.command, at: .seconds(1), held: [])
    #expect(row.press(.command, at: .seconds(2), held: []).isEmpty)
    #expect(row.lift(.command, at: .seconds(2) + .milliseconds(100), held: []).isEmpty)
    #expect(row.panel == nil)
    #expect(row.shown.latches[.command] == .off)
  }

  @Test("the panel's Paste sends no keys itself and asks for the row's Paste once")
  func paste() {
    var (row, _) = opened()
    _ = row.lift(.command, at: .seconds(1), held: [])
    #expect(row.choose(.paste, held: []).isEmpty)
    let first = row.takePanelPaste()
    let second = row.takePanelPaste()
    #expect(first)
    #expect(!second)
  }

  @Test("VoiceOver's action shows the person's commands with ⌘ as it was, and a command closes it")
  func voiceOver() throws {
    var row = KeyRowPresses()
    row.commands = [.find, .save]
    row.showPanel()
    #expect(row.shown.commands == [.find, .save])
    #expect(row.modifiers.isEmpty)
    let keys = row.choose(.find, held: [])
    #expect(try keys.contains(key(KeyCode.f, true, .command)))
    #expect(row.panel == nil)
  }

  @Test("another key, More's tray, a finger on the stage or the row hiding closes the panel")
  func closes() {
    var (row, _) = opened()
    _ = row.press(.escape, at: .seconds(1), held: [])
    #expect(row.panel == nil)
    row.showPanel()
    row.toggleTray()
    #expect(row.panel == nil)
    row.showPanel()
    row.stageTouched()
    #expect(row.panel == nil)
    row.showPanel()
    _ = row.hidden(held: [])
    #expect(row.panel == nil)
  }
}
