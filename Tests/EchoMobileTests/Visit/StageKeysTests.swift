import EchoFront
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoMobile

@MainActor
struct StageKeysTests {
  // `UIKeyModifierFlags`' bits, as UIKit gives them.
  private let shift = 1 << 17
  private let control = 1 << 18
  private let option = 1 << 19
  private let command = 1 << 20
  // HID usages, as `UIKey.keyCode` gives them.
  private let a = 0x04
  private let v = 0x19
  private let tab = 0x2B
  private let grave = 0x35
  private let leftControl = 0xE0
  private let leftShift = 0xE1
  private let leftOption = 0xE2
  private let leftCommand = 0xE3

  @Test("the control shortcut takes control while watching, and its up is swallowed")
  func shortcutWhileWatching() {
    let (keys, sent) = stage()
    #expect(keys.began(press(grave, control | command, "`")) == .toggle)
    #expect(keys.ended(press(grave, control | command, "`")) == .handled)
    #expect(sent.all.isEmpty)
  }

  @Test("while watching every other press goes on to the system, and nothing reaches the Mac")
  func watchingPassesOn() {
    let (keys, sent) = stage()
    #expect(keys.began(press(a)) == .passOn)
    #expect(keys.ended(press(a)) == .passOn)
    #expect(keys.began(press(leftCommand, command)) == .passOn)
    #expect(sent.all.isEmpty)
  }

  @Test("the modifier keys held as control begins go down on the Mac first")
  func heldGoDownFirst() throws {
    let (keys, sent) = stage()
    #expect(keys.began(press(leftShift, shift)) == .passOn)
    keys.start(input(sent))
    #expect(try sent.all == [key(KeyCode.leftShift, down: true, .shift)])
    #expect(keys.heldModifiers == .shift)
  }

  @Test("while controlling a key goes to the Mac and not on to the system, and the shortcut gives control back")
  func controllingSends() throws {
    let (keys, sent) = stage()
    keys.start(input(sent))
    #expect(keys.began(press(a)) == .handled)
    #expect(keys.ended(press(a)) == .handled)
    #expect(try sent.all == [key(0x00, down: true), key(0x00, down: false)])
    #expect(keys.began(press(grave, control | command, "`")) == .toggle)
  }

  @Test("while controlling only ⌘V goes on to the system, and its paste sends the V with ⌘, its up after")
  func pastePassesOn() throws {
    let (keys, sent) = stage()
    keys.start(input(sent))
    #expect(keys.began(press(leftCommand, command)) == .handled)
    #expect(keys.began(press(v, command, "v")) == .passOn)
    let paste = try #require(keys.paste())
    #expect(try InputMessage.key(paste.down) == key(0x09, down: true, .command))
    #expect(paste.up == nil)
    #expect(keys.ended(press(v, command, "v")) == .passOn)
    #expect(try sent.all.last == key(0x09, down: false, .command))
  }

  @Test("a paste UIKit's menu made before the stage saw a ⌘V sends the V down and up, and swallows its own up")
  func pasteFromTheMenu() throws {
    let (keys, sent) = stage()
    #expect(keys.paste() == nil)
    keys.start(input(sent))
    _ = keys.began(press(leftCommand, command))
    let paste = try #require(keys.paste())
    #expect(try InputMessage.key(paste.down) == key(0x09, down: true, .command))
    #expect(try paste.up.map(InputMessage.key) == key(0x09, down: false, .command))
    let before = sent.all.count
    #expect(keys.ended(press(v, command, "v")) == .handled)
    #expect(sent.all.count == before)
  }

  @Test("a held key repeats on the keys' clock until it comes up")
  func repeatsOnTheClock() async throws {
    let clock = ManualClock()
    let (keys, sent) = stage(clock: clock)
    keys.start(input(sent))
    _ = keys.began(press(a))
    await eventually { clock.sleeping == 1 }
    clock.advance(by: KeyRepeatPace.standard.delay)
    await eventually { sent.all.count == 2 }
    #expect(try sent.all.last == key(0x00, down: true))
    _ = keys.ended(press(a))
    await eventually { clock.sleeping == 0 }
    clock.advance(by: KeyRepeatPace.standard.delay)
    #expect(try sent.all == [key(0x00, down: true), key(0x00, down: true), key(0x00, down: false)])
  }

  @Test("the control shortcut stops the key repeating before it")
  func shortcutStopsRepeat() async {
    let clock = ManualClock()
    let (keys, sent) = stage(clock: clock)
    keys.start(input(sent))
    _ = keys.began(press(a))
    await eventually { clock.sleeping == 1 }
    _ = keys.began(press(leftControl, control))
    _ = keys.began(press(leftCommand, control | command))
    await eventually { clock.sleeping == 1 }
    #expect(keys.began(press(grave, control | command, "`")) == .toggle)
    await eventually { clock.sleeping == 0 }
  }

  @Test("a key let go after the shortcut's modifiers went down comes up on the Mac and stops repeating")
  func lookalikeUpGoes() async throws {
    let clock = ManualClock()
    let (keys, sent) = stage(clock: clock)
    keys.start(input(sent))
    _ = keys.began(press(grave, 0, "`"))
    _ = keys.began(press(leftControl, control))
    _ = keys.began(press(leftCommand, control | command))
    #expect(keys.ended(press(grave, control | command, "`")) == .handled)
    #expect(try sent.all.last == key(KeyCode.grave, down: false, [.control, .command]))
    await eventually { clock.sleeping == 0 }
    let before = sent.all.count
    clock.advance(by: KeyRepeatPace.standard.delay)
    #expect(sent.all.count == before)
  }

  @Test("⌥ held as control begins comes up on the Mac after ⌥Tab as keys")
  func heldOptionThroughRemapByKeys() throws {
    let (keys, sent) = stage()
    _ = keys.began(press(leftOption, option))
    keys.start(input(sent))
    _ = keys.began(press(tab, option, "\t"))
    _ = keys.ended(press(tab, option, "\t"))
    _ = keys.ended(press(leftOption))
    #expect(try sent.all.last == key(KeyCode.leftCommand, down: false))
    #expect(try sent.all.contains(key(KeyCode.leftOption, down: false)))
  }

  @Test("⌥ held as control begins comes up on the Mac after Switch Apps chosen by ⌥Tab")
  func heldOptionThroughRemapByMenu() throws {
    let (keys, sent) = stage()
    _ = keys.began(press(leftOption, option))
    keys.start(input(sent))
    keys.sendCommand(KeyCode.tab)
    _ = keys.ended(press(leftOption))
    #expect(try sent.all.last == key(KeyCode.leftCommand, down: false))
    #expect(try sent.all.contains(key(KeyCode.leftOption, down: false)))
  }

  @Test("control stopping sends nothing more and stops the repeat")
  func stopSendsNothing() async throws {
    let clock = ManualClock()
    let (keys, sent) = stage(clock: clock)
    keys.start(input(sent))
    _ = keys.began(press(a))
    await eventually { clock.sleeping == 1 }
    keys.stop()
    await eventually { clock.sleeping == 0 }
    #expect(keys.began(press(a)) == .passOn)
    #expect(try sent.all == [key(0x00, down: true)])
  }

  @Test("Switch Apps chosen with the pointer sends a quick ⌘Tab")
  func switchAppsByPointer() throws {
    let (keys, sent) = stage()
    keys.start(input(sent))
    keys.sendCommand(KeyCode.tab)
    #expect(
      try sent.all == [
        key(KeyCode.leftCommand, down: true, .command), key(KeyCode.tab, down: true, .command),
        key(KeyCode.tab, down: false, .command), key(KeyCode.leftCommand, down: false),
      ]
    )
  }

  @Test("Switch Apps chosen by ⌥Tab goes through the remap, and the Tab's own up is swallowed")
  func switchAppsByKeys() throws {
    let (keys, sent) = stage()
    keys.start(input(sent))
    _ = keys.began(press(leftOption, option))
    keys.sendCommand(KeyCode.tab)
    #expect(
      try sent.all == [
        key(KeyCode.leftOption, down: true, .option), key(KeyCode.leftOption, down: false),
        key(KeyCode.leftCommand, down: true, .command), key(KeyCode.tab, down: true, .command),
        key(KeyCode.tab, down: false, .command),
      ]
    )
    #expect(keys.ended(press(tab, option)) == .handled)
    #expect(sent.all.count == 5)
  }

  @Test("Quit App sends a quick ⌘Q, also with ⌥ held, as ⌥Q is no remap")
  func quitAppSendsCommandQ() throws {
    let (keys, sent) = stage()
    keys.start(input(sent))
    _ = keys.began(press(leftOption, option))
    keys.sendCommand(KeyCode.q)
    #expect(
      try sent.all == [
        key(KeyCode.leftOption, down: true, .option),
        key(KeyCode.leftCommand, down: true, [.option, .command]),
        key(KeyCode.q, down: true, [.option, .command]),
        key(KeyCode.q, down: false, [.option, .command]), key(KeyCode.leftCommand, down: false, .option),
      ]
    )
  }

  @Test("⌘ let go just before the scene resigned tells the switch line, once a leaving")
  func switchLineFromCommand() {
    let (keys, _) = stage()
    _ = keys.began(press(leftCommand, command, at: .milliseconds(1_000)))
    _ = keys.ended(press(leftCommand, 0, at: .milliseconds(1_488)))
    keys.resigned(at: .milliseconds(1_500))
    #expect(keys.switchLine(shown: 0) == .appSwitcher)
    #expect(keys.switchLine(shown: 0) == nil)
  }

  @Test("once the view stops taking the keys, no modifier key held before goes down as control begins")
  func forgetsHeld() {
    let (keys, sent) = stage()
    _ = keys.began(press(leftShift, shift))
    keys.forgetHeld()
    keys.start(input(sent))
    #expect(sent.all.isEmpty)
  }

  @Test("⌘. with ⌘ let go first still lets Esc up")
  func periodUpMatchesDown() throws {
    let (keys, sent) = stage()
    keys.start(input(sent))
    _ = keys.began(press(0xE3, 1 << 20))
    _ = keys.began(press(0x37, 0, MobileKeyCharacters.escape))
    _ = keys.ended(press(0xE3))
    _ = keys.ended(press(0x37, 0, "."))
    let escapeUp = InputMessage.key(try #require(Key(code: KeyCode.escape, down: false, modifiers: [])))
    #expect(sent.all.contains(escapeUp))
  }

  // A control shortcut of two modifiers, ⌃⌘`, so a modifier let go first still leaves one held.
  private static let graveChord = ControlShortcut(
    keyCode: KeyCode.grave,
    character: "`",
    modifiers: [.control, .command]
  )

  // Keys watching, with ⌃⌘` as the control shortcut and ⌥Tab remapped, and what reached the Mac.
  private func stage(clock: ManualClock = ManualClock()) -> (StageKeys, Recorder<InputMessage>) {
    (StageKeys(choice: { KeyboardChoice(shortcut: Self.graveChord) }, clock: clock), Recorder<InputMessage>())
  }

  private func input(_ sent: Recorder<InputMessage>) -> ViewerInput {
    ViewerInput(clipboard: .empty, send: { sent.record($0) })
  }

  private func press(_ usage: Int, _ flags: Int = 0, _ characters: String = "", at time: Duration = .zero) -> KeyPress {
    KeyPress(usage: usage, flags: flags, characters: characters, time: time)
  }

  private func key(_ code: UInt16, down: Bool, _ modifiers: Modifiers = []) throws -> InputMessage {
    .key(try #require(Key(code: code, down: down, modifiers: modifiers)))
  }
}
