import AppKit
import EchoFront
import EchoFrontTestSupport
import EchoTestClock
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoHost
@testable import EchoLink
@testable import EchoMac
@testable import EchoUI

@MainActor
struct PaneInputTests {
  private let pasteboard = NSPasteboard(name: NSPasteboard.Name("dev.theiskaa.echo.tests.\(UUID())"))

  @Test("a key the tap caught goes nowhere while control doesn't reach the other Mac")
  func caughtNotControlling() throws {
    let choices = PreferenceStore.inMemory()
    let recorder = Recorder<InputMessage>()
    let preferences = Preferences(choices)
    let picture = PictureView(events: .none, shortcut: { preferences.controlShortcut }, window: { nil })
    let routing = PaneInput(
      picture: picture,
      preferences: preferences,
      window: { nil },
      onToggle: {},
      controlChanged: {},
      heldFlags: { _ in [] }
    )
    routing.begin(VisitInput(clipboard: .live(Clipboard(pasteboard) { .ask })) { recorder.record($0) })
    let key = try #require(Key(code: KeyCode.c, down: true, modifiers: .command))
    routing.caught(key, isPaste: false)
    routing.caught(key, isPaste: true)
    #expect(!routing.controlling)
    #expect(recorder.all.isEmpty)
  }

  @Test("a mouse's wheel says where it is before it scrolls, so the other Mac scrolls what is under this pointer")
  func wheelSaysWhere() throws {
    let preferences = Preferences(PreferenceStore.inMemory())
    let picture = PictureView(events: .none, shortcut: { preferences.controlShortcut }, window: { nil })
    let side: CGFloat = 4_000
    picture.frame = CGRect(x: 0, y: 0, width: side, height: side)
    picture.shape = CGSize(width: side, height: side)
    let routing = PaneInput(
      picture: picture,
      preferences: preferences,
      window: { nil },
      onToggle: {},
      controlChanged: {},
      heldFlags: { _ in [] }
    )
    let recorder = Recorder<InputMessage>()
    routing.begin(VisitInput(clipboard: .live(Clipboard(pasteboard) { .ask })) { recorder.record($0) })
    routing.route(PreviewStates.controlling, covered: false)
    picture.isTakingInput = true
    let wheel = try #require(
      CGEvent(scrollWheelEvent2Source: nil, units: .line, wheelCount: 1, wheel1: -3, wheel2: 0, wheel3: 0)
    )
    wheel.location = CGPoint(x: 10, y: 10)
    picture.scrollWheel(with: try #require(NSEvent(cgEvent: wheel)))
    let kinds = recorder.all.map { message -> String in
      switch message {
      case .pointer: "pointer"
      case .scroll: "scroll"
      default: "other"
      }
    }
    #expect(kinds.suffix(2) == ["pointer", "scroll"])
    routing.end()
  }

  @Test("a key this Mac marked as a repeat never leaves the picture; the other Mac's pace makes the repeats")
  func ownRepeatStays() throws {
    let preferences = Preferences(PreferenceStore.inMemory())
    let picture = PictureView(events: .none, shortcut: { preferences.controlShortcut }, window: { nil })
    let keys = Recorder<Key>()
    picture.onKey = { key, _ in keys.record(key) }
    picture.isTakingInput = true
    for isARepeat in [false, true, true] {
      picture.keyDown(with: try deleteDown(isARepeat: isARepeat))
    }
    #expect(keys.all == [try #require(Key(code: KeyCode.delete, down: true, modifiers: []))])
  }

  @Test("a held key on a Mac viewer repeats at the other Mac's pace, and the window losing key stops it")
  func repeatsAtTheOtherMacsPace() async throws {
    let window = KeyWindow()
    let (routing, recorder, clock) = try controlling(in: window)
    let delete = try #require(Key(code: KeyCode.delete, down: true, modifiers: []))
    let deletes = { recorder.all.filter { $0 == .key(delete) }.count }
    routing.caught(delete, isPaste: false)
    await eventually { clock.sleeping == 1 }
    clock.advance(by: .milliseconds(225))
    await eventually { deletes() == 2 }
    window.key = false
    routing.route()
    #expect(!routing.controlling)
    await eventually { clock.sleeping == 0 }
    clock.advance(by: .seconds(1))
    #expect(deletes() == 2)
    #expect(recorder.all.last == .letGo(LetGo()))
    routing.end()
  }

  @Test("a Mac viewer choosing Watch with files on their way drops them and lets go at once, from a pause too")
  func watchDropsPaste() async throws {
    let paste = try #require(Key(code: KeyCode.v, down: true, modifiers: .command))
    let file = ClipboardCopy.files([URL(filePath: "/tmp/a.pdf")])
    var watching = PreviewStates.controlling
    watching.mode = .watching
    for paused in [false, true] {
      let preferences = Preferences(PreferenceStore.inMemory())
      let window = KeyWindow()
      let picture = PictureView(events: .none, shortcut: { preferences.controlShortcut }, window: { window })
      let routing = testInput(picture, preferences, in: window)
      let recorder = Recorder<InputMessage>()
      let pasted = Recorder<Void>()
      let dropped = Recorder<Void>()
      let input = VisitInput(
        clipboard: .live(Clipboard(pasteboard) { .ask }),
        pasting: { _ in pasted.record(()) },
        dropPastes: { dropped.record(()) },
        send: { recorder.record($0) }
      )
      let letGoes = { recorder.all.filter { $0 == .letGo(LetGo()) }.count }
      routing.begin(input)
      routing.route(PreviewStates.controlling, covered: false)
      try #require(routing.controlling)
      input.paste(paste, copy: HeldCopy { PasteCopy(file) })
      await eventually { pasted.all.count == 1 }
      if paused {
        routing.route(PreviewStates.paused, covered: false)
        #expect(letGoes() == 0)
        #expect(dropped.all.isEmpty)
      }
      routing.route(watching, covered: false)
      #expect(letGoes() == 1, "paused: \(paused)")
      #expect(dropped.all.count == 1, "paused: \(paused)")
      routing.end()
    }
  }

  @Test("a shortcut held on a Mac viewer, as ⌘Z, never sends this Mac's own repeats either")
  func ownShortcutRepeatStays() throws {
    let preferences = Preferences(PreferenceStore.inMemory())
    let picture = PictureView(events: .none, shortcut: { preferences.controlShortcut }, window: { nil })
    let keys = Recorder<Key>()
    picture.onKey = { key, _ in keys.record(key) }
    picture.isTakingInput = true
    for isARepeat in [false, true] {
      #expect(picture.performKeyEquivalent(with: try NSEvent.stroke(6, "z", flags: .command, isARepeat: isARepeat)))
    }
    #expect(keys.all == [try #require(Key(code: 6, down: true, modifiers: .command))])
  }

  @Test("Esc held, then ⌘: its repeats never switch control, and its up, held back by AppKit, still goes and stops it")
  func keyBeforeShortcutModifiers() async throws {
    let preferences = Preferences(PreferenceStore.inMemory())
    let clock = ManualClock()
    let window = KeyWindow()
    let toggles = Recorder<ViewerEvent>()
    var events = PaneEvents.none
    events.event = { toggles.record($0) }
    let picture = PictureView(events: events, shortcut: { preferences.controlShortcut }, window: { window })
    let routing = testInput(picture, preferences, in: window, clock: clock)
    let recorder = Recorder<InputMessage>()
    routing.begin(VisitInput(clipboard: .live(Clipboard(pasteboard) { .ask })) { recorder.record($0) })
    routing.route(PreviewStates.controlling, covered: false)
    try #require(routing.controlling)
    picture.keyDown(with: try NSEvent.stroke(KeyCode.escape, "\u{1B}"))
    await eventually { clock.sleeping == 1 }
    routing.caught(try #require(Key(code: KeyCode.leftCommand, down: true, modifiers: .command)), isPaste: false)
    #expect(
      picture.performKeyEquivalent(with: try NSEvent.stroke(KeyCode.escape, "\u{1B}", flags: .command, isARepeat: true))
    )
    picture.keyUpWithCommand(try NSEvent.stroke(KeyCode.escape, "\u{1B}", with: .keyUp, flags: .command))
    let up = try #require(Key(code: KeyCode.escape, down: false, modifiers: .command))
    #expect(recorder.all.contains(.key(up)))
    #expect(toggles.all.isEmpty)
    await eventually { clock.sleeping == 0 }
    let before = recorder.all.count
    clock.advance(by: .seconds(1))
    #expect(recorder.all.count == before)
    routing.end()
  }

  @Test("a ⌃⌘V control shortcut whose up was missed never swallows the up of an ordinary ⌘V pressed after it")
  func pasteAfterMissedShortcutUp() async throws {
    let preferences = Preferences(PreferenceStore.inMemory())
    preferences.controlShortcut = ControlShortcut(
      keyCode: KeyCode.v,
      character: "v",
      modifiers: [.control, .command]
    )
    let window = KeyWindow()
    let picture = PictureView(events: .none, shortcut: { preferences.controlShortcut }, window: { window })
    let routing = testInput(picture, preferences, in: window, clock: ManualClock())
    let recorder = Recorder<InputMessage>()
    routing.begin(VisitInput(clipboard: .live(Clipboard(pasteboard) { .ask })) { recorder.record($0) })
    routing.route(PreviewStates.controlling, covered: false)
    try #require(routing.controlling)
    routing.caught(try #require(Key(code: KeyCode.leftCommand, down: true, modifiers: .command)), isPaste: false)
    #expect(picture.performKeyEquivalent(with: try NSEvent.stroke(KeyCode.v, "v", flags: [.control, .command])))
    #expect(picture.performKeyEquivalent(with: try NSEvent.stroke(KeyCode.v, "v", flags: .command)))
    picture.keyUpWithCommand(try NSEvent.stroke(KeyCode.v, "v", with: .keyUp, flags: .command))
    let up = try #require(Key(code: KeyCode.v, down: false, modifiers: .command))
    await eventually { recorder.all.contains(.key(up)) }
    routing.end()
  }

  @Test("of the keys meant for another app's panel only the up of a key whose down went reaches the other Mac, once")
  func foreignOnlyForKeysSent() async throws {
    let preferences = Preferences(PreferenceStore.inMemory())
    let window = KeyWindow()
    let picture = PictureView(events: .none, shortcut: { preferences.controlShortcut }, window: { window })
    let routing = testInput(picture, preferences, in: window, clock: ManualClock())
    let recorder = Recorder<InputMessage>()
    routing.begin(VisitInput(clipboard: .live(Clipboard(pasteboard) { .ask })) { recorder.record($0) })
    routing.route(PreviewStates.controlling, covered: false)
    try #require(routing.controlling)
    let sent = recorder.all.count
    let typedDown = try #require(Key(code: 0, down: true, modifiers: []))
    let typedUp = try #require(Key(code: 0, down: false, modifiers: []))
    let option = try #require(Key(code: 58, down: true, modifiers: .option))
    let down = try #require(Key(code: 51, down: true, modifiers: []))
    let up = try #require(Key(code: 51, down: false, modifiers: []))
    routing.foreign(typedDown)
    routing.foreign(typedUp)
    routing.foreign(option)
    routing.caught(down, isPaste: false)
    routing.foreign(up)
    routing.caught(up, isPaste: false)
    await settle(turns: 100)
    #expect(Array(recorder.all.dropFirst(sent)) == [.key(down), .key(up)])
    routing.end()
  }

  @Test("a key typed in another app's panel stops the key held here repeating on the other Mac")
  func foreignKeyStopsRepeat() async throws {
    let (routing, recorder, clock) = try controlling()
    let held = try #require(Key(code: KeyCode.delete, down: true, modifiers: []))
    routing.caught(held, isPaste: false)
    await eventually { clock.sleeping == 1 }
    routing.foreign(try #require(Key(code: KeyCode.c, down: true, modifiers: [])))
    await eventually { clock.sleeping == 0 }
    #expect(!routing.repeats)
    clock.advance(by: .seconds(1))
    #expect(recorder.all.filter { $0 == .key(held) }.count == 1)
    routing.end()
  }

  @Test("a modifier pressed in another app's panel stops the key held here repeating, as another chord")
  func foreignModifierStopsRepeat() async throws {
    let (routing, recorder, clock) = try controlling()
    let held = try #require(Key(code: KeyCode.delete, down: true, modifiers: []))
    routing.caught(held, isPaste: false)
    await eventually { clock.sleeping == 1 }
    routing.foreign(try #require(Key(code: KeyCode.leftShift, down: true, modifiers: .shift)))
    await eventually { clock.sleeping == 0 }
    #expect(!routing.repeats)
    clock.advance(by: .seconds(1))
    #expect(recorder.all.filter { $0 == .key(held) }.count == 1)
    routing.end()
  }

  @Test("a key coming up in another app's panel with Shift held there comes up on the other Mac without it")
  func foreignUpCarriesOnlyWhatWent() async throws {
    let (routing, recorder, _) = try controlling()
    let sent = recorder.all.count
    let down = try #require(Key(code: KeyCode.delete, down: true, modifiers: []))
    routing.caught(down, isPaste: false)
    routing.foreign(try #require(Key(code: KeyCode.leftShift, down: true, modifiers: .shift)))
    routing.foreign(try #require(Key(code: KeyCode.delete, down: false, modifiers: .shift)))
    routing.foreign(try #require(Key(code: KeyCode.leftShift, down: false, modifiers: [])))
    let up = try #require(Key(code: KeyCode.delete, down: false, modifiers: []))
    #expect(Array(recorder.all.dropFirst(sent)) == [.key(down), .key(up)])
    #expect(heldThere(recorder) == InputState())
    routing.end()
  }

  @Test("a key's up carries the modifiers held on the other Mac, the other side's Shift too")
  func upCarriesModifiersHeldThere() throws {
    let (routing, recorder, _) = try controlling()
    let sent = recorder.all.count
    let shift = try #require(Key(code: KeyCode.rightShift, down: true, modifiers: .shift))
    let down = try #require(Key(code: KeyCode.c, down: true, modifiers: [.shift, .command]))
    routing.caught(shift, isPaste: false)
    routing.caught(down, isPaste: false)
    routing.caught(try #require(Key(code: KeyCode.c, down: false, modifiers: [.shift, .command])), isPaste: false)
    let up = try #require(Key(code: KeyCode.c, down: false, modifiers: .shift))
    #expect(Array(recorder.all.dropFirst(sent)) == [.key(shift), .key(down), .key(up)])
    routing.end()
  }

  @Test("a command from the menu named for the Mac goes once with its own keys, never while a key that went is down")
  func menuCommandGoesAlone() throws {
    let (routing, recorder, _) = try controlling()
    let sent = recorder.all.count
    routing.send(letter: "h", code: KeyCode.tab, modifiers: .command)
    let hide = ChordMessages.messages(letter: "h", code: KeyCode.tab, modifiers: .command)
    #expect(Array(recorder.all.dropFirst(sent)) == hide)
    let shift = try #require(Key(code: KeyCode.leftShift, down: true, modifiers: .shift))
    routing.caught(shift, isPaste: false)
    let held = recorder.all.count
    routing.send(letter: "q", code: KeyCode.tab, modifiers: .command)
    #expect(recorder.all.count == held)
    routing.end()
  }

  @Test("the pane holds keys while a key that went to the Mac is down there, so the menu named for it greys out")
  func holdsKeysWhileDown() throws {
    let (routing, _, _) = try controlling()
    #expect(!routing.holdsKeys)
    let shift = try #require(Key(code: KeyCode.leftShift, down: true, modifiers: .shift))
    routing.caught(shift, isPaste: false)
    #expect(routing.holdsKeys)
    routing.caught(try #require(Key(code: KeyCode.leftShift, down: false, modifiers: [])), isPaste: false)
    #expect(!routing.holdsKeys)
    routing.end()
  }

  @Test("Caps Lock switched on is no key held, so a command from the menu named for the Mac goes")
  func capsLockIsNoKeyHeld() throws {
    let (routing, recorder, _) = try controlling()
    routing.caught(try #require(Key(code: KeyCode.capsLock, down: true, modifiers: .capsLock)), isPaste: false)
    #expect(!routing.holdsKeys)
    let sent = recorder.all.count
    routing.send(letter: "z", code: KeyCode.tab, modifiers: .command)
    let undo = Array(recorder.all.dropFirst(sent))
    #expect(undo.first == .key(try #require(Key(code: KeyCode.leftCommand, down: true, modifiers: .command))))
    #expect(undo.contains(.text(try #require(TypedText("z")))))
    let shift = try #require(Key(code: KeyCode.leftShift, down: true, modifiers: [.shift, .capsLock]))
    routing.caught(shift, isPaste: false)
    #expect(routing.holdsKeys)
    routing.end()
  }

  @Test("a command from the menu named for the Mac leaves its Caps Lock on, and switching it off and on still goes")
  func capsLockStaysOnThere() throws {
    let (routing, recorder, _) = try controlling()
    let on = try #require(Key(code: KeyCode.capsLock, down: true, modifiers: .capsLock))
    routing.caught(on, isPaste: false)
    routing.send(letter: "z", code: KeyCode.tab, modifiers: .command)
    var mac = InputState()
    for message in recorder.all {
      mac.note(message)
    }
    #expect(mac.modifiers == .capsLock)
    #expect(mac.held.keys == [KeyCode.capsLock])
    routing.caught(try #require(Key(code: KeyCode.capsLock, down: false, modifiers: [])), isPaste: false)
    mac.note(try #require(recorder.all.last))
    #expect(mac.modifiers.isEmpty)
    #expect(mac.held.keys.isEmpty)
    routing.caught(on, isPaste: false)
    mac.note(try #require(recorder.all.last))
    #expect(mac.modifiers == .capsLock)
    #expect(mac.held.keys == [KeyCode.capsLock])
    routing.end()
  }

  @Test("⌘W held on a Mac viewer goes once, never repeating to close one window after another, while ⇧→ repeats")
  func commandHeldGoesOnce() async throws {
    let (routing, recorder, clock) = try controlling()
    let close = try #require(Key(code: 13, down: true, modifiers: .command))
    routing.caught(close, isPaste: false)
    #expect(!routing.repeats)
    clock.advance(by: .seconds(1))
    #expect(recorder.all.filter { $0 == .key(close) }.count == 1)
    let select = try #require(Key(code: KeyCode.right, down: true, modifiers: .shift))
    routing.caught(select, isPaste: false)
    #expect(routing.repeats)
    await clock.until(asleep: .milliseconds(225))
    clock.advance(by: .milliseconds(225))
    await clock.until(asleep: .milliseconds(30))
    #expect(recorder.all.filter { $0 == .key(select) }.count == 2)
    routing.end()
  }

  @Test("on a Mac viewer command right held repeats, and control D held goes once")
  func macTable() async throws {
    let (routing, recorder, clock) = try controlling()
    let before = recorder.all.count
    let endOfLine = try #require(Key(code: KeyCode.right, down: true, modifiers: .command))
    routing.caught(endOfLine, isPaste: false)
    #expect(routing.repeats)
    await clock.until(asleep: .milliseconds(225))
    clock.advance(by: .milliseconds(225))
    await clock.until(asleep: .milliseconds(30))
    routing.caught(try #require(Key(code: KeyCode.right, down: false, modifiers: .command)), isPaste: false)
    let controlD = try #require(Key(code: KeyCode.d, down: true, modifiers: .control))
    routing.caught(controlD, isPaste: false)
    #expect(!routing.repeats)
    clock.advance(by: .seconds(1))
    routing.caught(try #require(Key(code: KeyCode.d, down: false, modifiers: .control)), isPaste: false)
    // The ups carry the modifiers held there, and no ⌘ or ⌃ went down there by itself.
    let endOfLineUp = try #require(Key(code: KeyCode.right, down: false, modifiers: []))
    let controlDUp = try #require(Key(code: KeyCode.d, down: false, modifiers: []))
    #expect(
      Array(recorder.all.dropFirst(before)) == [
        .key(endOfLine), .key(endOfLine), .key(endOfLineUp), .key(controlD), .key(controlDUp),
      ]
    )
    routing.end()
  }

  @Test("a key held as the visit ends never comes up on the Mac of the next visit")
  func heldAcrossVisits() throws {
    let (routing, _, _) = try controlling()
    routing.caught(try #require(Key(code: KeyCode.delete, down: true, modifiers: [])), isPaste: false)
    routing.end()
    let next = Recorder<InputMessage>()
    routing.begin(VisitInput(clipboard: .live(Clipboard(pasteboard) { .ask })) { next.record($0) })
    routing.route(PreviewStates.controlling, covered: false)
    try #require(routing.controlling)
    let sent = next.all.count
    routing.caught(try #require(Key(code: KeyCode.delete, down: false, modifiers: [])), isPaste: false)
    #expect(next.all.count == sent)
    routing.end()
  }

  @Test("a key held as another visit begins over this one never comes up on the new Mac")
  func heldAcrossABegin() throws {
    let (routing, _, _) = try controlling()
    routing.caught(try #require(Key(code: KeyCode.delete, down: true, modifiers: [])), isPaste: false)
    let next = Recorder<InputMessage>()
    routing.begin(VisitInput(clipboard: .live(Clipboard(pasteboard) { .ask })) { next.record($0) })
    routing.route(PreviewStates.controlling, covered: false)
    try #require(routing.controlling)
    let sent = next.all.count
    routing.caught(try #require(Key(code: KeyCode.delete, down: false, modifiers: [])), isPaste: false)
    #expect(next.all.count == sent)
    routing.end()
  }

  @Test("a key held as another Space comes on screen is let go there, stops repeating, and its up never goes after")
  func heldAcrossASpaceChange() async throws {
    let window = KeyWindow()
    let (routing, recorder, clock) = try controlling(in: window)
    let held = try #require(Key(code: KeyCode.delete, down: true, modifiers: []))
    routing.caught(held, isPaste: false)
    await eventually { clock.sleeping == 1 }
    // As the Space watch routes again on a change of Space.
    window.onSpace = false
    routing.route()
    #expect(!routing.controlling)
    #expect(recorder.all.last == .letGo(LetGo()))
    await eventually { clock.sleeping == 0 }
    clock.advance(by: .seconds(1))
    window.onSpace = true
    routing.route()
    try #require(routing.controlling)
    let sent = recorder.all.count
    routing.caught(try #require(Key(code: KeyCode.delete, down: false, modifiers: [])), isPaste: false)
    #expect(recorder.all.count == sent)
    #expect(recorder.all.filter { $0 == .key(held) }.count == 1)
    routing.end()
  }

  @Test("⌘Esc held through taking control switches once and sends nothing, Esc let go first")
  func takeOverEscFirst() throws {
    let (routing, picture, toggles, recorder) = try takenByShortcut()
    picture.keyUpWithCommand(try NSEvent.stroke(KeyCode.escape, "\u{1B}", with: .keyUp, flags: .command))
    routing.caught(try #require(Key(code: KeyCode.leftCommand, down: false, modifiers: [])), isPaste: false)
    #expect(toggles.all == [.toggleControl])
    #expect(!recorder.all.contains { if case .key = $0 { true } else { false } })
    routing.end()
  }

  @Test("⌘Esc held through taking control switches once and sends nothing, ⌘ let go first")
  func takeOverCommandFirst() throws {
    let (routing, picture, toggles, recorder) = try takenByShortcut()
    routing.caught(try #require(Key(code: KeyCode.leftCommand, down: false, modifiers: [])), isPaste: false)
    picture.keyUp(with: try NSEvent.stroke(KeyCode.escape, "\u{1B}", with: .keyUp))
    #expect(toggles.all == [.toggleControl])
    #expect(!recorder.all.contains { if case .key = $0 { true } else { false } })
    routing.end()
  }

  @Test("⌘ still held after ⌘Esc took control goes down before a key it modifies, and comes up after it")
  func takeOverThenCommandKey() throws {
    let (routing, picture, _, recorder) = try takenByShortcut()
    picture.keyUpWithCommand(try NSEvent.stroke(KeyCode.escape, "\u{1B}", with: .keyUp, flags: .command))
    let sent = recorder.all.count
    let command = try #require(Key(code: KeyCode.leftCommand, down: true, modifiers: .command))
    let down = try #require(Key(code: KeyCode.c, down: true, modifiers: .command))
    let up = try #require(Key(code: KeyCode.c, down: false, modifiers: .command))
    let commandUp = try #require(Key(code: KeyCode.leftCommand, down: false, modifiers: []))
    routing.caught(down, isPaste: false)
    routing.caught(up, isPaste: false)
    routing.caught(commandUp, isPaste: false)
    #expect(Array(recorder.all.dropFirst(sent)) == [.key(command), .key(down), .key(up), .key(commandUp)])
    #expect(heldThere(recorder) == InputState())
    routing.end()
  }

  @Test("⌘ kept back by ⌘Esc and let go in another app's panel never goes down later with a key the other ⌘ modifies")
  func withheldLetGoInAPanel() throws {
    let (routing, picture, _, recorder) = try takenByShortcut()
    picture.keyUpWithCommand(try NSEvent.stroke(KeyCode.escape, "\u{1B}", with: .keyUp, flags: .command))
    routing.foreign(try #require(Key(code: KeyCode.leftCommand, down: false, modifiers: [])))
    let right = try #require(Key(code: KeyCode.rightCommand, down: true, modifiers: .command))
    let down = try #require(Key(code: KeyCode.c, down: true, modifiers: .command))
    routing.caught(right, isPaste: false)
    routing.caught(down, isPaste: false)
    routing.caught(try #require(Key(code: KeyCode.c, down: false, modifiers: .command)), isPaste: false)
    routing.caught(try #require(Key(code: KeyCode.rightCommand, down: false, modifiers: [])), isPaste: false)
    #expect(heldThere(recorder) == InputState())
    routing.end()
  }

  @Test("⌘ kept back by ⌘Esc never goes with Shift pressed after it, so a Shift-click after ⌘ comes up is no ⌘-click")
  func withheldNeverRidesAnotherModifier() throws {
    let (routing, picture, _, recorder) = try takenByShortcut()
    picture.keyUpWithCommand(try NSEvent.stroke(KeyCode.escape, "\u{1B}", with: .keyUp, flags: .command))
    let sent = recorder.all.count
    let shift = try #require(Key(code: KeyCode.leftShift, down: true, modifiers: [.shift, .command]))
    routing.caught(shift, isPaste: false)
    routing.caught(try #require(Key(code: KeyCode.leftCommand, down: false, modifiers: .shift)), isPaste: false)
    let shiftThere = try #require(Key(code: KeyCode.leftShift, down: true, modifiers: .shift))
    #expect(Array(recorder.all.dropFirst(sent)) == [.key(shiftThere)])
    #expect(heldThere(recorder).modifiers == .shift)
    routing.end()
  }

  @Test("the modifiers held as control begins are only those the pane's own source says, never this Mac's keyboard")
  func heldOnlyFromItsSource() throws {
    for held in [NSEvent.ModifierFlags(), .command] {
      let recorder = Recorder<InputMessage>()
      let preferences = Preferences(PreferenceStore.inMemory())
      let window = KeyWindow()
      let picture = PictureView(events: .none, shortcut: { preferences.controlShortcut }, window: { window })
      let flags = NSEvent.ModifierFlags(rawValue: held.rawValue | (held.isEmpty ? 0 : 0x08))
      let pane = testInput(picture, preferences, in: window, clock: ManualClock(), heldFlags: { _ in flags })
      pane.begin(VisitInput(clipboard: .live(Clipboard(pasteboard) { .ask })) { recorder.record($0) })
      pane.route(PreviewStates.controlling, covered: false)
      try #require(pane.controlling)
      let command = try #require(Key(code: KeyCode.leftCommand, down: true, modifiers: .command))
      let downs = recorder.all.filter { if case .key = $0 { true } else { false } }
      #expect(downs == (held.isEmpty ? [] : [.key(command)]), "held: \(held.rawValue)")
      pane.end()
    }
  }

  @Test("Shift held with ⌘Esc as it takes control goes down on the other Mac, the shortcut's own ⌘ doesn't")
  func onlyTheShortcutsModifiersKeptBack() throws {
    let recorder = Recorder<InputMessage>()
    let preferences = Preferences(PreferenceStore.inMemory())
    let window = KeyWindow()
    let picture = PictureView(events: .none, shortcut: { preferences.controlShortcut }, window: { window })
    let flags = NSEvent.ModifierFlags(rawValue: NSEvent.ModifierFlags([.command, .shift]).rawValue | 0x08 | 0x02)
    let pane = testInput(picture, preferences, in: window, clock: ManualClock(), heldFlags: { _ in flags })
    pane.begin(VisitInput(clipboard: .live(Clipboard(pasteboard) { .ask })) { recorder.record($0) })
    #expect(picture.performKeyEquivalent(with: try NSEvent.stroke(KeyCode.escape, "\u{1B}", flags: .command)))
    pane.route(PreviewStates.controlling, covered: false)
    try #require(pane.controlling)
    let shift = try #require(Key(code: KeyCode.leftShift, down: true, modifiers: .shift))
    #expect(recorder.all.filter { if case .key = $0 { true } else { false } } == [.key(shift)])
    pane.end()
  }

  @Test("⌘Esc while controlling gives control back once, sends no Esc, and lets go of the ⌘ that went")
  func wayOut() throws {
    let preferences = Preferences(PreferenceStore.inMemory())
    let window = KeyWindow()
    let toggles = Recorder<ViewerEvent>()
    var events = PaneEvents.none
    events.event = { toggles.record($0) }
    let picture = PictureView(events: events, shortcut: { preferences.controlShortcut }, window: { window })
    let routing = testInput(picture, preferences, in: window, clock: ManualClock())
    let recorder = Recorder<InputMessage>()
    routing.begin(VisitInput(clipboard: .live(Clipboard(pasteboard) { .ask })) { recorder.record($0) })
    routing.route(PreviewStates.controlling, covered: false)
    try #require(routing.controlling)
    let command = try #require(Key(code: KeyCode.leftCommand, down: true, modifiers: .command))
    routing.caught(command, isPaste: false)
    #expect(picture.performKeyEquivalent(with: try NSEvent.stroke(KeyCode.escape, "\u{1B}", flags: .command)))
    #expect(
      picture.performKeyEquivalent(with: try NSEvent.stroke(KeyCode.escape, "\u{1B}", flags: .command, isARepeat: true))
    )
    var watching = PreviewStates.controlling
    watching.mode = .watching
    routing.route(watching, covered: false)
    picture.keyUp(with: try NSEvent.stroke(KeyCode.escape, "\u{1B}", with: .keyUp, flags: .command))
    routing.caught(try #require(Key(code: KeyCode.leftCommand, down: false, modifiers: [])), isPaste: false)
    #expect(toggles.all == [.toggleControl])
    let keys = recorder.all.filter { if case .key = $0 { true } else { false } }
    #expect(keys == [.key(command)])
    #expect(recorder.all.last == .letGo(LetGo()))
    routing.end()
  }

  // What the other Mac holds after the messages sent: no key, and the modifiers its next click carries.
  private func heldThere(_ recorder: Recorder<InputMessage>) -> InputState {
    recorder.all.reduce(into: InputState()) { $0.note($1) }
  }

  // A visit whose control ⌘Esc took through the picture, ⌘ and Esc still down, its repeat come too.
  private func takenByShortcut() throws -> (PaneInput, PictureView, Recorder<ViewerEvent>, Recorder<InputMessage>) {
    let preferences = Preferences(PreferenceStore.inMemory())
    let window = KeyWindow()
    let toggles = Recorder<ViewerEvent>()
    var events = PaneEvents.none
    events.event = { toggles.record($0) }
    let picture = PictureView(events: events, shortcut: { preferences.controlShortcut }, window: { window })
    let routing = testInput(
      picture,
      preferences,
      in: window,
      clock: ManualClock(),
      heldFlags: { _ in NSEvent.ModifierFlags(rawValue: NSEvent.ModifierFlags.command.rawValue | 0x08) }
    )
    let recorder = Recorder<InputMessage>()
    routing.begin(VisitInput(clipboard: .live(Clipboard(pasteboard) { .ask })) { recorder.record($0) })
    #expect(picture.performKeyEquivalent(with: try NSEvent.stroke(KeyCode.escape, "\u{1B}", flags: .command)))
    routing.route(PreviewStates.controlling, covered: false)
    try #require(routing.controlling)
    #expect(
      picture.performKeyEquivalent(with: try NSEvent.stroke(KeyCode.escape, "\u{1B}", flags: .command, isARepeat: true))
    )
    return (routing, picture, toggles, recorder)
  }

  private func testInput(
    _ picture: PictureView,
    _ preferences: Preferences,
    in window: KeyWindow,
    clock: any Clock<Duration> = ManualClock(),
    heldFlags: @escaping (CGEventSourceStateID) -> NSEvent.ModifierFlags = { _ in [] }
  ) -> PaneInput {
    PaneInput(
      picture: picture,
      preferences: preferences,
      window: { window },
      onToggle: {},
      controlChanged: {},
      clock: clock,
      catchesKeys: { false },
      heldFlags: heldFlags,
      holdsButton: { false }
    )
  }

  // A visit controlled through the picture, no keys caught by a tap, with repeats on a clock the test moves.
  private func controlling(in window: KeyWindow = KeyWindow()) throws -> (
    PaneInput, Recorder<InputMessage>, ManualClock
  ) {
    let preferences = Preferences(PreferenceStore.inMemory())
    let clock = ManualClock()
    let picture = PictureView(events: .none, shortcut: { preferences.controlShortcut }, window: { window })
    let routing = testInput(picture, preferences, in: window, clock: clock)
    let recorder = Recorder<InputMessage>()
    routing.begin(VisitInput(clipboard: .live(Clipboard(pasteboard) { .ask })) { recorder.record($0) })
    routing.pace = try #require(KeyRepeatPace(delayMicroseconds: 225_000, intervalMicroseconds: 30_000))
    routing.route(PreviewStates.controlling, covered: false)
    try #require(routing.controlling)
    return (routing, recorder, clock)
  }

  private func deleteDown(isARepeat: Bool) throws -> NSEvent {
    try NSEvent.stroke(KeyCode.delete, "\u{7F}", isARepeat: isARepeat)
  }

  @Test("each key that is the person typing is told, held or repeated, and a shortcut such as ⌘C never is")
  func typingTold() async throws {
    let preferences = Preferences(PreferenceStore.inMemory())
    let clock = ManualClock()
    let window = KeyWindow()
    let picture = PictureView(events: .none, shortcut: { preferences.controlShortcut }, window: { window })
    let routing = testInput(picture, preferences, in: window, clock: clock)
    var told = 0
    routing.typed = { told += 1 }
    routing.begin(VisitInput(clipboard: .live(Clipboard(pasteboard) { .ask })) { _ in })
    routing.pace = try #require(KeyRepeatPace(delayMicroseconds: 225_000, intervalMicroseconds: 30_000))
    routing.route(PreviewStates.controlling, covered: false)
    try #require(routing.controlling)
    let copy = try #require(Key(code: KeyCode.c, down: true, modifiers: .command))
    routing.caught(copy, isPaste: false)
    routing.caught(try #require(Key(code: KeyCode.c, down: false, modifiers: .command)), isPaste: false)
    #expect(told == 0)
    let letter = try #require(Key(code: KeyCode.c, down: true, modifiers: []))
    routing.caught(letter, isPaste: false)
    #expect(told == 1)
    await eventually { clock.sleeping == 1 }
    clock.advance(by: .milliseconds(225))
    await eventually { told == 2 }
    routing.caught(try #require(Key(code: KeyCode.c, down: false, modifiers: [])), isPaste: false)
    let wordBack = try #require(Key(code: KeyCode.delete, down: true, modifiers: .option))
    routing.caught(wordBack, isPaste: false)
    #expect(told == 3)
    routing.end()
  }

  @Test("the window keyed again while input is held, as the palette gives control back, sends nothing copied here")
  func heldThroughGiveBack() throws {
    let preferences = Preferences(PreferenceStore.inMemory())
    let window = KeyWindow()
    window.key = false
    let picture = PictureView(events: .none, shortcut: { preferences.controlShortcut }, window: { window })
    let routing = testInput(picture, preferences, in: window)
    let recorder = Recorder<InputMessage>()
    routing.begin(VisitInput(clipboard: .live(Clipboard(pasteboard) { .alwaysAllow })) { recorder.record($0) })
    routing.route(PreviewStates.controlling, covered: false)
    pasteboard.clearContents()
    pasteboard.setString("copied here", forType: .string)
    routing.held = true
    window.key = true
    routing.route()
    var watching = PreviewStates.controlling
    watching.mode = .watching
    routing.route(watching, covered: false)
    routing.held = false
    let copies = recorder.all.filter { message in
      guard case .clipboard = message else {
        return false
      }
      return true
    }
    #expect(!routing.controlling)
    #expect(copies.isEmpty)
    routing.end()
  }

  @Test(
    "while a viewer controls this Mac, its window becoming key sends nothing to the Mac it shows until this Mac's own person is there"
  )
  func thirdMacWaitsForPerson() throws {
    let window = KeyWindow()
    window.key = false
    let (routing, recorder) = try beingViewed(in: window)
    window.key = true
    routing.route()
    #expect(!routing.controlling)
    #expect(recorder.all.isEmpty)
    // The person presses at the window: it is in control before the press reaches the picture, with what they copied
    // here last and none of the ⌘ the viewer holds here.
    routing.person.came(try .byPerson(.mouse(.leftMouseDown, at: .zero, in: window)))
    #expect(routing.controlling)
    #expect(recorder.all == [.clipboard(try #require(ClipboardText("copied here")))])
    routing.end()
  }

  @Test("a viewer controlling this Mac that brings the window's Space back finds nothing going to the third Mac")
  func viewerBringsSpaceBack() async throws {
    let window = KeyWindow()
    let (routing, _) = try beingViewed(in: window)
    routing.person.came(try .byPerson(.mouse(.leftMouseDown, at: .zero, in: window)))
    try #require(routing.controlling)
    window.onSpace = false
    routing.route()
    await Task {}.value
    window.onSpace = true
    routing.route()
    #expect(!routing.controlling)
    routing.end()
  }

  @Test("a viewer coming while the person types to the third Mac has the key held there let go, until their next one")
  func viewerComesWhileTyping() throws {
    let window = KeyWindow()
    let (routing, recorder) = try beingViewed(in: window, from: false)
    routing.person.came(try .byPerson(.mouse(.leftMouseDown, at: .zero, in: window)))
    let letter = try #require(Key(code: KeyCode.c, down: true, modifiers: []))
    routing.caught(letter, isPaste: false)
    try #require(recorder.all.last == .key(letter))
    routing.person.viewed(by: HostState.usingKey)
    #expect(!routing.controlling)
    #expect(recorder.all.last == .letGo(LetGo()))
    routing.person.came(try .byPerson(.stroke(KeyCode.c, "c", window: window.windowNumber)))
    #expect(routing.controlling)
    routing.end()
  }

  // A visit in Control as a viewer controls this Mac, or before one does: the viewer copied something here, or the
  // person did, and ⌘ is held here, by the viewer once there is one.
  private func beingViewed(in window: KeyWindow, from start: Bool = true) throws -> (
    PaneInput, Recorder<InputMessage>
  ) {
    let preferences = Preferences(PreferenceStore.inMemory())
    let picture = PictureView(events: .none, shortcut: { preferences.controlShortcut }, window: { window })
    let command = NSEvent.ModifierFlags(rawValue: NSEvent.ModifierFlags.command.rawValue | 0x08)
    let routing = testInput(picture, preferences, in: window) { $0 == .hidSystemState ? [] : command }
    let recorder = Recorder<InputMessage>()
    routing.begin(VisitInput(clipboard: .live(Clipboard(pasteboard) { .alwaysAllow })) { recorder.record($0) })
    routing.person.viewed(by: start ? HostState.usingKey : nil)
    pasteboard.clearContents()
    pasteboard.setString("copied here", forType: .string)
    routing.route(PreviewStates.controlling, covered: false)
    return (routing, recorder)
  }
}
