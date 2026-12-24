import CoreGraphics
import EchoFront
import EchoWire
import Testing

@testable import EchoMobile
@testable import EchoUI

struct KeyRowCommandsTests {
  private let landing = CGPoint(x: 200, y: 20)
  // Undo's and Redo's tiles above the row.
  private let frames: [MacCommand: CGRect] = [
    .undo: CGRect(x: 0, y: -100, width: 90, height: 70),
    .redo: CGRect(x: 100, y: -100, width: 90, height: 70),
  ]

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
    #expect(row.shown.commands == KeyRowCommands.standard)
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

  @Test("⌘ held with another of the row's keys opens no panel, as a chord does")
  func chord() {
    var row = KeyRowPresses()
    _ = row.press(.command, at: .zero, held: [])
    _ = row.press(.shift, at: .milliseconds(100), held: [])
    #expect(row.panelDue == nil)
    #expect(row.openPanel(at: .seconds(1), held: []).isEmpty)
    #expect(row.modifiers == [.command, .shift])
  }

  @Test("⌘ held as More brings the other keys opens no panel, so one of them goes with it")
  func chordAcrossPages() {
    var row = KeyRowPresses()
    _ = row.press(.command, at: .zero, held: [])
    row.toggleShortcuts()
    #expect(row.panelDue == nil)
    #expect(row.modifiers == .command)
  }

  @Test("⌘ waiting in a scrolling middle while a finger lands on the stage opens no panel once its press comes")
  func waitingThenStage() {
    var row = KeyRowPresses()
    row.landed(.command, at: .zero)
    row.stageTouched()
    _ = row.press(.command, at: .milliseconds(400), held: [])
    #expect(row.panelDue == nil)
    #expect(row.modifiers == .command)
  }

  @Test("⌘ waiting in a scrolling middle and held still opens the panel half a second after it landed")
  func waitingStill() {
    var row = KeyRowPresses()
    row.landed(.command, at: .seconds(1))
    _ = row.press(.command, at: .seconds(1) + .milliseconds(400), held: [])
    #expect(row.panelDue == .seconds(1) + CommandPanel.hold)
  }

  @Test("the finger's lift on a command chooses it and closes the panel")
  func liftChooses() throws {
    var (row, _) = opened()
    row.moved(.command, to: CGPoint(x: 40, y: -60))
    #expect(row.shown.under == .undo)
    #expect(row.lift(.command, at: .seconds(1), held: []).isEmpty)
    #expect(row.panel == nil)
    #expect(row.takeCommand() == .undo)
    #expect(row.takeCommand() == nil)
  }

  @Test("a lift on no command leaves the panel open, and a tap on one chooses it")
  func letGoAndTap() throws {
    var (row, _) = opened()
    #expect(row.lift(.command, at: .seconds(1), held: []).isEmpty)
    #expect(row.cancel(.command, held: []).isEmpty)
    #expect(row.panel != nil)
    #expect(row.takeCommand() == nil)
    row.choose(.redo)
    #expect(row.panel == nil)
    #expect(row.takeCommand() == .redo)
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

  @Test("the panel's Paste is chosen once, as any command is, and taken once")
  func paste() {
    var (row, _) = opened()
    _ = row.lift(.command, at: .seconds(1), held: [])
    row.choose(.paste)
    let first = row.takeCommand()
    let second = row.takeCommand()
    #expect(first == .paste)
    #expect(second == nil)
  }

  @Test("VoiceOver's action shows the person's commands with ⌘ as it was, and a command closes it")
  func voiceOver() {
    var row = KeyRowPresses()
    row.commands = [.find, .save]
    row.showPanel()
    #expect(row.shown.commands == [.find, .save])
    #expect(row.modifiers.isEmpty)
    row.choose(.find)
    #expect(row.takeCommand() == .find)
    #expect(row.panel == nil)
  }

  @Test("with every command turned off, ⌘ held stays a held ⌘ and VoiceOver's action opens no empty panel")
  func noCommandsNoPanel() throws {
    var row = KeyRowPresses()
    row.commands = []
    _ = row.press(.command, at: .zero, held: [])
    row.moved(.command, to: landing)
    #expect(row.panelDue == nil)
    #expect(row.openPanel(at: CommandPanel.hold, held: []).isEmpty)
    #expect(row.panel == nil)
    #expect(row.modifiers == .command)
    row.showPanel()
    #expect(row.panel == nil)
    #expect(!row.shown.offersCommands)
  }

  @Test("another key, More, a finger on the stage or the row hiding closes the panel")
  func closes() {
    var (row, _) = opened()
    _ = row.press(.escape, at: .seconds(1), held: [])
    #expect(row.panel == nil)
    row.showPanel()
    row.toggleShortcuts()
    #expect(row.panel == nil)
    row.showPanel()
    row.stageTouched()
    #expect(row.panel == nil)
    row.showPanel()
    _ = row.hidden(held: [])
    #expect(row.panel == nil)
  }

  // A scrolling middle's touch on ⌘, as its key's button and slide tell it, played into the row: each told at `time`.
  private func play(_ events: [KeyRowEvent], on row: inout KeyRowPresses, at time: Duration) {
    for event in events {
      switch event {
      case .landed(let key): row.landed(key, at: time)
      case .press(let key): _ = row.press(key, at: time, held: [])
      case .moved(let key, let point): row.moved(key, to: point)
      case .lift(let key): _ = row.lift(key, at: time, held: [])
      case .cancel(let key): _ = row.cancel(key, held: [])
      default: break
      }
    }
  }

  @Test("⌘ in a scrolling middle whose finger moved past a tap's slack before its hold opens no panel")
  func scrollingDriftOpensNoPanel() {
    var touch = KeyRowTouch()
    var row = KeyRowPresses()
    play(touch.land(.command, moving: false), on: &row, at: .zero)
    let drifted = CGPoint(x: landing.x + StageGesture.holdSlack + 1, y: landing.y)
    play(touch.slide(.command, .held(landing: landing, now: drifted)), on: &row, at: KeyRowLayout.hold)
    #expect(row.panelDue == nil)
    #expect(row.modifiers == .command)
  }

  @Test("⌘ held still in a scrolling middle slides to the command where it lifts, leaving ⌘ off, in either order")
  func scrollingSlideChooses() {
    for buttonFirst in [true, false] {
      var touch = KeyRowTouch()
      var row = KeyRowPresses()
      play(touch.land(.command, moving: false), on: &row, at: .zero)
      play(touch.slide(.command, .held(landing: landing, now: landing)), on: &row, at: KeyRowLayout.hold)
      #expect(row.panelDue == CommandPanel.hold)
      _ = row.openPanel(at: CommandPanel.hold, held: [])
      row.panelLaidOut(frames)
      play(touch.end(.command, panel: true), on: &row, at: .seconds(1))
      play(touch.slide(.command, .moved(CGPoint(x: 40, y: -60))), on: &row, at: .seconds(1))
      #expect(row.shown.under == .undo)
      if buttonFirst {
        play(touch.lift(.command, moving: false), on: &row, at: .seconds(1))
      }
      play(touch.slide(.command, .lifted(CGPoint(x: 140, y: -60))), on: &row, at: .seconds(1))
      if !buttonFirst {
        play(touch.lift(.command, moving: false), on: &row, at: .seconds(1))
      }
      #expect(row.takeCommand() == .redo)
      #expect(row.panel == nil)
      #expect(row.shown.latches[.command] == .off)
      #expect(row.modifiers.isEmpty)
    }
  }
}
