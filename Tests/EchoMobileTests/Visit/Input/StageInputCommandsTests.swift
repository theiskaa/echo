import CoreGraphics
import EchoFront
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

@MainActor
struct StageInputCommandsTests {
  private let clock = ManualClock()
  // A player that keeps what it plays.
  private final class Played {
    var haptics: [Haptic] = []
  }

  // Input controlling Studio, whose haptics play to `played`.
  private func felt(by played: Played) -> (StageInput, Recorder<InputMessage>) {
    let player = HapticPlayer(prepare: { _ in }, play: { haptic, _ in played.haptics.append(haptic) })
    return StageInput.controlling(clock: clock, haptics: player) { true }
  }

  // ⌘'s ups sent so far.
  private func commandUps(_ sent: Recorder<InputMessage>) throws -> Int {
    let up = try InputMessage.key(KeyCode.leftCommand, false)
    return sent.all.filter { $0 == up }
      .count
  }

  @Test("⌘ held still on the row for half a second opens the panel over the pad, and ⌘ comes up as it opens")
  func panelOpens() async throws {
    let played = Played()
    let (input, sent) = felt(by: played)
    input.row(.press(.command), at: .seconds(1))
    input.row(.moved(.command, CGPoint(x: 10, y: 10)), at: .seconds(1))
    #expect(try sent.all.last == .key(KeyCode.leftCommand, true, .command))
    await eventually { clock.sleeping > 0 }
    clock.advance(by: .milliseconds(499))
    #expect(input.row.commands == nil)
    clock.advance(by: .milliseconds(1))
    await eventually { input.row.commands != nil }
    #expect(input.row.commands == KeyRowCommands.standard)
    #expect(try sent.all.last == .key(KeyCode.leftCommand, false))
    #expect(played.haptics.contains(.light))
  }

  @Test("a finger landing on the stage before the panel opens keeps ⌘ held for a ⌘-click, and no panel opens")
  func stageFirst() async throws {
    let (input, sent) = StageInput.controlling(clock: clock)
    input.row(.press(.command), at: .zero)
    await eventually { clock.sleeping > 0 }
    input.fingerLanded(at: .milliseconds(200))
    clock.advance(by: .seconds(1))
    await eventually { clock.sleeping == 0 }
    #expect(input.row.commands == nil)
    #expect(try commandUps(sent) == 0)
    #expect(input.keys.rowModifiers == .command)
  }

  @Test(
    "⌘ held as another finger taps All Keys or the Keyboard key opens no panel, and stays down for the next key",
    arguments: [KeyRowKey.allKeys, .keyboard]
  )
  func besideAnotherKey(_ other: KeyRowKey) async throws {
    let (input, sent) = StageInput.controlling(clock: clock)
    input.row(.press(.command), at: .zero)
    await eventually { clock.sleeping > 0 }
    input.row(.press(other), at: .milliseconds(200))
    // Nothing waits to open the panel any more, though no time went by.
    await eventually { clock.sleeping == 0 }
    #expect(try commandUps(sent) == 0)
    #expect(input.keys.rowModifiers == .command)
  }

  @Test("a command tapped on the panel goes as ⌘ with its letter typed, which the Mac's layout makes its key")
  func tapped() throws {
    let (input, sent) = StageInput.controlling()
    input.row(.showCommands, at: .zero)
    #expect(input.row.commands != nil)
    input.row(.command(.undo), at: .seconds(1))
    let z = try #require(TypedText("z"))
    #expect(
      try Array(sent.all.suffix(3)) == [
        .key(KeyCode.leftCommand, true, .command), .text(z), .key(KeyCode.leftCommand, false),
      ]
    )
    #expect(input.row.commands == nil)
  }

  @Test("a shortcut of ⇧⌘5 goes once as its character typed with exactly its modifiers, using up a ⌃ held once")
  func characterShortcut() throws {
    let toolbar = RowShortcut(id: "t", name: "", modifiers: [.shift, .command], key: .character("5"))
    let (input, sent) = StageInput.kept(choice: KeyboardChoice(shortcuts: [toolbar]))
    input.show(.controlling)
    input.row(.press(.control), at: .zero)
    input.row(.lift(.control), at: .zero)
    let before = sent.all.count
    input.row(.press(.shortcut("t")), at: .seconds(1))
    input.row(.lift(.shortcut("t")), at: .seconds(1))
    let five = try #require(TypedText("5"))
    #expect(
      try Array(sent.all.dropFirst(before)) == [
        .key(KeyCode.leftControl, false),
        .key(KeyCode.leftShift, true, .shift),
        .key(KeyCode.leftCommand, true, [.shift, .command]),
        .text(five),
        .key(KeyCode.leftCommand, false, .shift),
        .key(KeyCode.leftShift, false),
      ]
    )
  }

  @Test("⌘ held still and slid onto a command goes as it lifts")
  func slidAndLifted() async throws {
    let (input, sent) = StageInput.controlling(clock: clock)
    input.row(.press(.command), at: .zero)
    input.row(.moved(.command, CGPoint(x: 10, y: 10)), at: .zero)
    await eventually { clock.sleeping > 0 }
    clock.advance(by: CommandPanel.hold)
    await eventually { input.row.commands != nil }
    input.row(.commandsLaidOut([.copy: CGRect(x: 0, y: -100, width: 90, height: 70)]), at: .seconds(1))
    input.row(.moved(.command, CGPoint(x: 40, y: -60)), at: .seconds(1))
    input.row(.lift(.command), at: .seconds(1))
    input.row(.cancel(.command), at: .seconds(1))
    let c = try #require(TypedText("c"))
    #expect(sent.all.contains(.text(c)))
    #expect(try sent.all.last == .key(KeyCode.leftCommand, false))
    #expect(input.row.commands == nil)
  }

  @Test("q typed on the on-screen keyboard while Switch Apps is held goes as ⌘Q, never as text here")
  func onScreenQuits() throws {
    let (input, sent) = StageInput.controlling()
    input.row(.press(.switchApps), at: .zero)
    input.type("q")
    let q = try #require(TypedText("q"))
    #expect(sent.all.last == .text(q))
    #expect(input.keys.isSwitching)
    #expect(input.keys.rowModifiers == .command)
  }

  @Test("each step of a slide while Switch Apps is held is felt as a picker's tick")
  func stepsFelt() {
    let played = Played()
    let (input, _) = felt(by: played)
    input.row(.press(.switchApps), at: .zero)
    input.slideSwitcher(by: 40)
    clock.advance(by: .milliseconds(200))
    input.slideSwitcher(by: 40)
    clock.advance(by: .milliseconds(200))
    input.slideSwitcher(by: 10)
    #expect(played.haptics.filter { $0 == .selection }.count == 2)
  }

  @Test("letting go of Switch Apps after a slide switches, ⌘ coming up once")
  func slideAndLift() throws {
    let (input, sent) = StageInput.controlling()
    input.row(.press(.switchApps), at: .zero)
    input.slideSwitcher(by: 40)
    #expect(try Array(sent.all.suffix(2)) == [.key(KeyCode.tab, true, .command), .key(KeyCode.tab, false, .command)])
    input.row(.lift(.switchApps), at: .milliseconds(100))
    input.row(.cancel(.switchApps), at: .milliseconds(100))
    #expect(try commandUps(sent) == 1)
    #expect(!input.keys.isSwitching)
  }

  @Test("the scene going while Switch Apps is held lets ⌘ up once, and the finger's lift after it sends nothing")
  func backgrounded() throws {
    let (input, sent) = StageInput.controlling()
    input.row(.press(.switchApps), at: .zero)
    input.sceneDisconnected()
    #expect(try commandUps(sent) == 1)
    let count = sent.all.count
    input.row(.lift(.switchApps), at: .seconds(1))
    input.row(.cancel(.switchApps), at: .seconds(1))
    input.slideSwitcher(by: 80)
    #expect(sent.all.count == count)
  }

  @Test("control stopping while Switch Apps is held lets everything go, and the finger's lift sends nothing")
  func controlLost() {
    let (input, sent) = StageInput.controlling()
    input.row(.press(.switchApps), at: .zero)
    input.show(.watching)
    #expect(sent.all.last == .letGo(LetGo()))
    let count = sent.all.count
    input.row(.lift(.switchApps), at: .seconds(1))
    #expect(sent.all.count == count)
  }

  @Test("Q from a hardware keyboard while Switch Apps is held goes with ⌘, quitting the app picked, once")
  func hardwareQuits() throws {
    let (input, sent) = StageInput.controlling()
    input.row(.press(.switchApps), at: .zero)
    _ = input.began(KeyPress(usage: 0x14, flags: 0, characters: "q", time: .seconds(1)))
    _ = input.ended(KeyPress(usage: 0x14, flags: 0, characters: "q", time: .seconds(1)))
    #expect(try Array(sent.all.suffix(2)) == [.key(KeyCode.q, true, .command), .key(KeyCode.q, false, .command)])
    #expect(input.keys.isSwitching)
  }

  @Test("a finger on the pad while Switch Apps is held steps the switcher, never ending it")
  func padTouchKeepsSwitcher() {
    let (input, _) = StageInput.controlling()
    input.row(.press(.switchApps), at: .zero)
    input.fingerLanded(at: .milliseconds(100))
    #expect(input.keys.holdsSwitcher)
    #expect(input.keys.isSwitching)
  }

  // `UIKeyModifierFlags`' bits and HID usages, as UIKit gives them.
  private let shift = 1 << 17
  private let control = 1 << 18
  private let option = 1 << 19
  private let leftControl = 0xE0
  private let leftShift = 0xE1
  private let leftOption = 0xE2

  // The modifiers the Mac holds as a text goes: those of the last key before it.
  private func heldAtText(_ sent: Recorder<InputMessage>) -> Modifiers? {
    guard let text = sent.all.lastIndex(where: { if case .text = $0 { true } else { false } }) else {
      return nil
    }
    return sent.all[..<text]
      .compactMap { message -> Modifiers? in
        if case .key(let key) = message { key.modifiers } else { nil }
      }
      .last
  }

  // The modifiers the Mac holds after the last key sent.
  private func heldAfter(_ sent: Recorder<InputMessage>) -> Modifiers? {
    sent.all.compactMap { message -> Modifiers? in
      if case .key(let key) = message { key.modifiers } else { nil }
    }
    .last
  }

  @Test("Quit App with ⌃ held on a hardware keyboard goes as ⌘Q alone, never locking the Mac, and ⌃ is held again")
  func quitWithControlHeld() throws {
    let (input, sent) = StageInput.controlling()
    _ = input.began(.test(leftControl, control))
    let before = sent.all.count
    input.run(.quitApp)
    let q = try #require(TypedText("q"))
    #expect(
      try Array(sent.all.dropFirst(before)) == [
        .key(KeyCode.leftControl, false), .key(KeyCode.leftCommand, true, .command), .text(q),
        .key(KeyCode.leftCommand, false), .key(KeyCode.leftControl, true, .control),
      ]
    )
  }

  @Test("Quit App after ⌘. went as a bare Esc with ⌘ held still types Q with ⌘, never a q")
  func quitAfterCommandPeriod() {
    let (input, sent) = StageInput.controlling()
    _ = input.began(.test(0xE3, 1 << 20))
    _ = input.began(.test(0x37, 0, MobileKeyCharacters.escape))
    _ = input.ended(.test(0x37, 0, MobileKeyCharacters.escape))
    input.run(.quitApp)
    #expect(heldAtText(sent) == .command)
    #expect(heldAfter(sent) == .command)
  }

  @Test("Copy after ⌥Tab, ⌥ still held, and Paste from Mac types C with ⌘ alone, never with ⌥")
  func copyAfterMacPaste() {
    let (input, sent) = StageInput.controlling()
    _ = input.began(.test(leftOption, option))
    _ = input.began(.test(0x2B, option, "\t"))
    _ = input.ended(.test(0x2B, option, "\t"))
    input.pasteMacCopy()
    input.run(.copy)
    #expect(heldAtText(sent) == .command)
  }

  @Test("Spotlight from the menu with ⌃ and ⌥ held goes as ⌘Space alone, never ⌃⌥Space")
  func spotlightWithControlOptionHeld() throws {
    let (input, sent) = StageInput.controlling()
    _ = input.began(.test(leftControl, control))
    _ = input.began(.test(leftOption, control | option))
    input.sendCommand(KeyCode.space)
    let spaces = sent.all.compactMap { message -> Key? in
      if case .key(let key) = message, key.code == KeyCode.space { key } else { nil }
    }
    let down = try #require(Key(code: KeyCode.space, down: true, modifiers: .command))
    let up = try #require(Key(code: KeyCode.space, down: false, modifiers: .command))
    #expect(spaces == [down, up])
  }

  @Test("Switch App from the panel while a hardware Tab is held sends no second Tab down")
  func switchAppWithTabHeld() {
    let (input, sent) = StageInput.controlling()
    _ = input.began(.test(0x2B))
    input.run(.switchApp)
    _ = input.ended(.test(0x2B))
    let tabs = sent.all.compactMap { message -> Bool? in
      if case .key(let key) = message, key.code == KeyCode.tab { key.down } else { nil }
    }
    #expect(tabs == [true, false])
  }

  @Test("a Tab or Space held from a keyboard or the keys row greys out Switch Apps or Spotlight until it comes up")
  func commandKeysHeld() {
    let (input, sent) = StageInput.controlling()
    #expect(input.commandKeysDown.isEmpty)
    _ = input.began(.test(0x2B))
    #expect(input.commandKeysDown == [KeyCode.tab])
    let before = sent.all.count
    input.sendCommand(KeyCode.tab)
    #expect(sent.all.count == before)
    _ = input.began(.test(0x2C))
    #expect(input.commandKeysDown == [KeyCode.tab, KeyCode.space])
    _ = input.ended(.test(0x2B))
    #expect(input.commandKeysDown == [KeyCode.space])
    _ = input.ended(.test(0x2C))
    #expect(input.commandKeysDown.isEmpty)
    input.row(.press(.space), at: .zero)
    #expect(input.commandKeysDown == [KeyCode.space])
    input.row(.lift(.space), at: .milliseconds(100))
    #expect(input.commandKeysDown.isEmpty)
    _ = input.began(.test(0x2B))
    input.show(.watching)
    #expect(input.commandKeysDown.isEmpty)
  }

  @Test("Quit App with ⌥ and ⇧ held goes as ⌘Q alone, never logging out, and both are held again after")
  func quitWithOptionShiftHeld() {
    let (input, sent) = StageInput.controlling()
    _ = input.began(.test(leftShift, shift))
    _ = input.began(.test(leftOption, shift | option))
    input.run(.quitApp)
    #expect(heldAtText(sent) == .command)
    #expect(heldAfter(sent) == [.shift, .option])
  }

  @Test("the panel's Undo with ⇧ held on a hardware keyboard goes as ⌘Z, never Redo, and ⇧ is held again after")
  func undoWithShiftHeld() {
    let (input, sent) = StageInput.controlling()
    _ = input.began(.test(leftShift, shift))
    input.row(.showCommands, at: .zero)
    input.row(.command(.undo), at: .seconds(1))
    #expect(heldAtText(sent) == .command)
    #expect(heldAfter(sent) == .shift)
  }

  @Test("Spotlight from the menu with ⇧ locked on the row goes as ⌘Space alone, and ⇧ is held on the Mac after")
  func spotlightWithShiftLocked() throws {
    let (input, sent) = StageInput.controlling()
    input.tapRow(.shift)
    input.tapRow(.shift, at: .milliseconds(200))
    let before = sent.all.count
    input.sendCommand(KeyCode.space)
    #expect(
      try Array(sent.all.dropFirst(before)) == [
        .key(KeyCode.leftShift, false), .key(KeyCode.leftCommand, true, .command),
        .key(KeyCode.space, true, .command), .key(KeyCode.space, false, .command), .key(KeyCode.leftCommand, false),
        .key(KeyCode.leftShift, true, .shift),
      ]
    )
    #expect(input.row.latches[.shift] == .locked)
  }

  @Test("⇧ held once on the row is used up before a command, so Quit App never goes with it")
  func onceUsedUpBefore() {
    let (input, sent) = StageInput.controlling()
    input.tapRow(.shift)
    input.run(.quitApp)
    #expect(heldAtText(sent) == .command)
    #expect(heldAfter(sent) == [])
    #expect(input.row.latches[.shift] == .off)
  }

  @Test("with ⇧ and ⌘ locked, ⇧ comes up around Copy and goes back down, so the next click is still ⇧⌘")
  func lockedRestored() {
    let (input, sent) = StageInput.controlling()
    for key in [KeyRowKey.shift, .command] {
      input.tapRow(key)
      input.tapRow(key, at: .milliseconds(200))
    }
    input.row(.showCommands, at: .seconds(1))
    input.row(.command(.copy), at: .seconds(1))
    #expect(heldAtText(sent) == .command)
    #expect(heldAfter(sent) == [.command, .shift])
  }

  @Test("with ⌘ locked a command goes without pressing ⌘ again, and ⌘ stays locked")
  func commandLocked() throws {
    let (input, sent) = StageInput.controlling()
    input.tapRow(.command)
    input.tapRow(.command, at: .milliseconds(200))
    let before = sent.all.count
    input.row(.showCommands, at: .seconds(1))
    input.row(.command(.copy), at: .seconds(1))
    let c = try #require(TypedText("c"))
    #expect(Array(sent.all.dropFirst(before)) == [.text(c)])
    #expect(input.row.latches[.command] == .locked)
  }

  @Test("the panel's Switch App goes as one ⌘Tab, ⌘ up after it")
  func switchAppOnce() throws {
    let (input, sent) = StageInput.controlling()
    input.row(.showCommands, at: .zero)
    input.row(.command(.switchApp), at: .seconds(1))
    #expect(
      try Array(sent.all.suffix(4)) == [
        .key(KeyCode.leftCommand, true, .command), .key(KeyCode.tab, true, .command),
        .key(KeyCode.tab, false, .command), .key(KeyCode.leftCommand, false),
      ]
    )
  }

  @Test("⇧ and ⌥ kept down after ⇧⌥Tab, Q quits the app picked with ⌘ alone, never logging out")
  func remappedQuitAlone() throws {
    let (input, sent) = StageInput.controlling()
    _ = input.began(.test(leftShift, shift))
    _ = input.began(.test(leftOption, shift | option))
    _ = input.began(.test(0x2B, shift | option, "\t"))
    _ = input.ended(.test(0x2B, shift | option, "\t"))
    _ = input.began(.test(0x14, shift | option, "q"))
    #expect(try sent.all.last == .key(KeyCode.q, true, .command))
  }

  @Test("the row's ⌥ with the row's Space goes as ⌥Space, never as Spotlight")
  func rowOptionSpaceLiteral() throws {
    let (input, sent) = StageInput.controlling()
    input.tapRow(.option)
    input.tapRow(.space, at: .milliseconds(200))
    #expect(sent.all.contains(try .key(KeyCode.space, true, .option)))
    #expect(!sent.all.contains(try .key(KeyCode.leftCommand, true, .command)))
  }

  @Test("the panel's Paste chosen asks its caller to paste once, sends nothing itself, and a closed panel asks nothing")
  func panelPasteAsksOnce() {
    let (input, sent) = StageInput.controlling()
    #expect(!input.row(.showCommands, at: .zero))
    #expect(input.row(.command(.paste), at: .zero))
    #expect(!input.row(.press(.escape), at: .zero))
    #expect(!input.row(.lift(.escape), at: .zero))
    #expect(!input.row(.showCommands, at: .zero))
    #expect(!input.row(.closeCommands, at: .zero))
    #expect(sent.all.count == 2)
  }
}
