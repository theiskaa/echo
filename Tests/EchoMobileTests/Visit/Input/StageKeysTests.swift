import EchoFront
import EchoTestClock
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
  private let rightControl = 0xE4
  private let rightShift = 0xE5
  private let rightCommand = 0xE7
  private let period = 0x37
  private let k = 0x0E

  @Test("the control shortcut takes control while watching, and its up is swallowed")
  func shortcutWhileWatching() {
    let (keys, sent) = stage()
    #expect(keys.began(.test(grave, control | command, "`")) == .toggle)
    #expect(keys.ended(.test(grave, control | command, "`")) == .handled)
    #expect(sent.all.isEmpty)
  }

  @Test("while watching every other press goes on to the system, and nothing reaches the Mac")
  func watchingPassesOn() {
    let (keys, sent) = stage()
    #expect(keys.began(.test(a)) == .passOn)
    #expect(keys.ended(.test(a)) == .passOn)
    #expect(keys.began(.test(leftCommand, command)) == .passOn)
    #expect(sent.all.isEmpty)
  }

  @Test("while watching ⌘V is told apart, so the note can say to take control, and still nothing reaches the Mac")
  func pasteWhileWatching() {
    let (keys, sent) = stage()
    #expect(keys.began(.test(v, command, "v")) == .watchingPaste)
    #expect(keys.began(.test(v, 0, "v")) == .passOn)
    #expect(sent.all.isEmpty)
  }

  @Test("the modifier keys held as control begins go down on the Mac first")
  func heldGoDownFirst() throws {
    let (keys, sent) = stage()
    #expect(keys.began(.test(leftShift, shift)) == .passOn)
    keys.start(input(sent))
    #expect(try sent.all == [key(KeyCode.leftShift, down: true, .shift)])
    #expect(keys.heldModifiers == .shift)
  }

  @Test("while controlling a key goes to the Mac and not on to the system, and the shortcut gives control back")
  func controllingSends() throws {
    let (keys, sent) = stage()
    keys.start(input(sent))
    #expect(keys.began(.test(a)) == .handled)
    #expect(keys.ended(.test(a)) == .handled)
    #expect(try sent.all == [key(0x00, down: true), key(0x00, down: false)])
    #expect(keys.began(.test(grave, control | command, "`")) == .toggle)
  }

  @Test("while controlling ⌃⌘K opens the palette and neither its down nor its up reaches the Mac")
  func paletteWhileControlling() {
    let (keys, sent) = stage()
    keys.start(input(sent))
    #expect(keys.began(.test(k, control | command, "k")) == .palette)
    #expect(keys.ended(.test(k, control | command, "k")) == .handled)
    #expect(sent.all.isEmpty)
  }

  @Test("with ⌃ latched on the row, a hardware ⌘K opens the palette while controlling, and no K reaches the Mac")
  func paletteWithALatch() {
    let (keys, sent) = stage()
    keys.start(input(sent))
    keys.row { $0.press(.control, at: .zero, held: $1) }
    keys.row { $0.lift(.control, at: .milliseconds(100), held: $1) }
    _ = keys.began(.test(leftCommand, command))
    #expect(keys.began(.test(k, command, "k")) == .palette)
    #expect(keys.ended(.test(k, command, "k")) == .handled)
    #expect(!sent.all.contains { if case .key(let key) = $0 { key.code == KeyCode.k } else { false } })
  }

  @Test("a hardware ⌃⌘K opens the palette over a shortcut matched with the row's latched ⇧, and ⌘K reaches the Mac")
  func hardwarePaletteBeforeALatchedShortcut() throws {
    let shortcut = ControlShortcut(keyCode: KeyCode.k, character: "k", modifiers: [.shift, .control, .command])
    let keys = StageKeys(choice: { KeyboardChoice(shortcut: shortcut) }, clock: ManualClock())
    let sent = Recorder<InputMessage>()
    keys.start(input(sent))
    keys.row { $0.press(.shift, at: .zero, held: $1) }
    keys.row { $0.lift(.shift, at: .milliseconds(100), held: $1) }
    #expect(keys.began(.test(k, control | command, "k")) == .palette)
    #expect(keys.ended(.test(k, control | command, "k")) == .handled)
    let plain = StageKeys(choice: { KeyboardChoice(shortcut: shortcut) }, clock: ManualClock())
    let typed = Recorder<InputMessage>()
    plain.start(input(typed))
    #expect(plain.began(.test(k, command, "k")) == .handled)
    #expect(plain.ended(.test(k, command, "k")) == .handled)
    #expect(try typed.all == [key(KeyCode.k, down: true, .command), key(KeyCode.k, down: false, .command)])
  }

  @Test("a ⌘ held while the keys went elsewhere goes down on the Mac with the next key, and comes up with its own up")
  func modifierHeldAcrossACover() throws {
    let (keys, sent) = stage()
    keys.start(input(sent))
    _ = keys.began(.test(leftCommand, command))
    keys.stop()
    keys.forgetHeld()
    keys.start(input(sent))
    let before = sent.all.count
    #expect(keys.began(.test(a, command, "a")) == .handled)
    #expect(keys.ended(.test(a, command, "a")) == .handled)
    #expect(keys.ended(.test(leftCommand, 0)) == .handled)
    #expect(
      try Array(sent.all.dropFirst(before)) == [
        key(KeyCode.leftCommand, down: true, .command), key(0x00, down: true, .command),
        key(0x00, down: false, .command), key(KeyCode.leftCommand, down: false),
      ]
    )
  }

  @Test("a right ⌘ held while the keys went elsewhere lets go of the ⌘ that stood for it as it comes up")
  func rightModifierHeldAcrossACover() throws {
    let (keys, sent) = stage()
    keys.start(input(sent))
    _ = keys.began(.test(rightCommand, command))
    keys.stop()
    keys.forgetHeld()
    keys.start(input(sent))
    _ = keys.began(.test(a, command, "a"))
    _ = keys.ended(.test(a, command, "a"))
    _ = keys.ended(.test(rightCommand, 0))
    #expect(try sent.all.last == key(KeyCode.leftCommand, down: false))
    #expect(keys.heldModifiers.isEmpty)
  }

  @Test("a ⌘ held while the keys went elsewhere goes down on the Mac with a modifier's press too, so its up lets it go")
  func modifierHeldAcrossACoverThenAModifier() throws {
    let (keys, sent) = stage()
    keys.start(input(sent))
    _ = keys.began(.test(leftCommand, command))
    keys.stop()
    keys.forgetHeld()
    keys.start(input(sent))
    _ = keys.began(.test(leftShift, shift | command))
    _ = keys.ended(.test(leftShift, shift | command))
    _ = keys.ended(.test(leftCommand, command))
    #expect(commandsDown(sent.all).isEmpty)
    let last = try #require(lastModifiers(sent.all))
    #expect(!last.contains(.command))
  }

  @Test("both ⌘ keys held, the one taken as held across a cover and the other pressed after, keep ⌘ till both are up")
  func bothSidesOfAnAssumedModifier() throws {
    for (first, second) in [(leftCommand, rightCommand), (rightCommand, leftCommand)] {
      let (keys, sent) = stage()
      keys.start(input(sent))
      _ = keys.began(.test(first, command))
      keys.stop()
      keys.forgetHeld()
      keys.start(input(sent))
      _ = keys.began(.test(a, command, "a"))
      _ = keys.ended(.test(a, command, "a"))
      _ = keys.began(.test(second, command))
      _ = keys.ended(.test(first, command))
      #expect(!commandsDown(sent.all).isEmpty, "first: \(first)")
      _ = keys.ended(.test(second, command))
      #expect(commandsDown(sent.all).isEmpty, "first: \(first)")
      let last = try #require(lastModifiers(sent.all))
      #expect(!last.contains(.command), "first: \(first)")
    }
  }

  // The ⌘ keys down on the Mac after what was sent to it.
  private func commandsDown(_ messages: [InputMessage]) -> Set<UInt16> {
    messages.reduce(into: Set<UInt16>()) { down, message in
      guard case .key(let key) = message, key.code == KeyCode.leftCommand || key.code == KeyCode.rightCommand else {
        return
      }
      if key.down {
        down.insert(key.code)
      } else {
        down.remove(key.code)
      }
    }
  }

  // The modifiers the last key sent went with, which the Mac's next click takes.
  private func lastModifiers(_ messages: [InputMessage]) -> Modifiers? {
    messages.reversed()
      .lazy
      .compactMap { message -> Modifiers? in
        if case .key(let key) = message { key.modifiers } else { nil }
      }
      .first
  }

  @Test("while watching ⌃⌘K goes on to the system, where the menu's ⌘K opens the palette")
  func paletteWhileWatching() {
    let (keys, sent) = stage()
    #expect(keys.began(.test(k, control | command, "k")) == .passOn)
    #expect(sent.all.isEmpty)
  }

  @Test("while controlling only ⌘V goes on to the system, and its paste sends the V with ⌘, its up after")
  func pastePassesOn() throws {
    let (keys, sent) = stage()
    keys.start(input(sent))
    #expect(keys.began(.test(leftCommand, command)) == .handled)
    #expect(keys.began(.test(v, command, "v")) == .passOn)
    let paste = try #require(keys.paste())
    #expect(try InputMessage.key(paste.down) == key(0x09, down: true, .command))
    #expect(paste.up == nil)
    #expect(keys.ended(.test(v, command, "v")) == .passOn)
    #expect(try sent.all.last == key(0x09, down: false, .command))
  }

  @Test("a paste UIKit's menu made before the stage saw a ⌘V sends the V down and up, and swallows its own up")
  func pasteFromTheMenu() throws {
    let (keys, sent) = stage()
    #expect(keys.paste() == nil)
    keys.start(input(sent))
    _ = keys.began(.test(leftCommand, command))
    let paste = try #require(keys.paste())
    #expect(try InputMessage.key(paste.down) == key(0x09, down: true, .command))
    #expect(try paste.up.map(InputMessage.key) == key(0x09, down: false, .command))
    let before = sent.all.count
    #expect(keys.ended(.test(v, command, "v")) == .handled)
    #expect(sent.all.count == before)
  }

  @Test("a held ⌘V whose paste sent nothing pastes nothing as it repeats, and its V never comes up on the Mac")
  func refusedPasteSwallowsItsUp() {
    let (keys, sent) = stage()
    keys.start(input(sent))
    _ = keys.began(.test(leftCommand, command))
    #expect(keys.began(.test(v, command, "v")) == .passOn)
    keys.refusePaste()
    #expect(keys.refusesPaste)
    let before = sent.all.count
    #expect(keys.ended(.test(v, command, "v")) == .passOn)
    #expect(sent.all.count == before)
    #expect(!keys.refusesPaste)
  }

  @Test("a menu's Paste that sent nothing leaves a V held on the keyboard to come up on the Mac")
  func refusedMenuPasteKeepsHeldV() throws {
    let (keys, sent) = stage()
    keys.start(input(sent))
    #expect(keys.began(.test(v, 0, "v")) == .handled)
    keys.refusePaste()
    #expect(keys.ended(.test(v, 0, "v")) == .handled)
    #expect(try sent.all.last == key(0x09, down: false))
  }

  @Test("a held key repeats on the keys' clock until it comes up")
  func repeatsOnTheClock() async throws {
    let clock = ManualClock()
    let (keys, sent) = stage(clock: clock)
    keys.start(input(sent))
    _ = keys.began(.test(a))
    await eventually { clock.sleeping == 1 }
    clock.advance(by: KeyRepeatPace.standard.delay)
    await eventually { sent.all.count == 2 }
    #expect(try sent.all.last == key(0x00, down: true))
    _ = keys.ended(.test(a))
    await eventually { clock.sleeping == 0 }
    clock.advance(by: KeyRepeatPace.standard.delay)
    #expect(try sent.all == [key(0x00, down: true), key(0x00, down: true), key(0x00, down: false)])
  }

  @Test(
    "the stage no longer taking the keys lets each key held come up on the Mac, modifiers last, and nothing repeats"
  )
  func forgetHeldLetsUp() async throws {
    let clock = ManualClock()
    let (keys, sent) = stage(clock: clock)
    keys.start(input(sent))
    _ = keys.began(.test(leftShift, shift))
    _ = keys.began(.test(a, shift))
    await eventually { clock.sleeping == 1 }
    keys.forgetHeld()
    await eventually { clock.sleeping == 0 }
    clock.advance(by: KeyRepeatPace.standard.delay)
    #expect(
      try sent.all == [
        key(KeyCode.leftShift, down: true, .shift), key(0x00, down: true, .shift), key(0x00, down: false, .shift),
        key(KeyCode.leftShift, down: false),
      ]
    )
  }

  @Test("a key held before the control shortcut stops repeating as the shortcut's keys go down")
  func shortcutStopsRepeat() async {
    let clock = ManualClock()
    let (keys, sent) = stage(clock: clock)
    keys.start(input(sent))
    _ = keys.began(.test(leftControl, control))
    _ = keys.began(.test(a, control))
    await eventually { clock.sleeping == 1 }
    _ = keys.began(.test(leftCommand, control | command))
    #expect(keys.began(.test(grave, control | command, "`")) == .toggle)
    await eventually { clock.sleeping == 0 }
  }

  @Test("a key let go after the shortcut's modifiers went down comes up on the Mac and stops repeating")
  func lookalikeUpGoes() async throws {
    let clock = ManualClock()
    let (keys, sent) = stage(clock: clock)
    keys.start(input(sent))
    _ = keys.began(.test(grave, 0, "`"))
    _ = keys.began(.test(leftControl, control))
    _ = keys.began(.test(leftCommand, control | command))
    #expect(keys.ended(.test(grave, control | command, "`")) == .handled)
    #expect(try sent.all.last == key(KeyCode.grave, down: false, [.control, .command]))
    await eventually { clock.sleeping == 0 }
    let before = sent.all.count
    clock.advance(by: KeyRepeatPace.standard.delay)
    #expect(sent.all.count == before)
  }

  @Test("⌥ held as control begins comes up on the Mac after ⌥Tab as keys")
  func heldOptionThroughRemapByKeys() throws {
    let (keys, sent) = stage()
    _ = keys.began(.test(leftOption, option))
    keys.start(input(sent))
    _ = keys.began(.test(tab, option, "\t"))
    _ = keys.ended(.test(tab, option, "\t"))
    _ = keys.ended(.test(leftOption))
    #expect(try sent.all.last == key(KeyCode.leftCommand, down: false))
    #expect(try sent.all.contains(key(KeyCode.leftOption, down: false)))
  }

  @Test("⌥ held as control begins comes up on the Mac after Switch Apps chosen by ⌥Tab")
  func heldOptionThroughRemapByMenu() throws {
    let (keys, sent) = stage()
    _ = keys.began(.test(leftOption, option))
    keys.start(input(sent))
    keys.sendCommand(KeyCode.tab)
    _ = keys.ended(.test(leftOption))
    #expect(try sent.all.last == key(KeyCode.leftCommand, down: false))
    #expect(try sent.all.contains(key(KeyCode.leftOption, down: false)))
  }

  @Test("⌥ held on a hardware keyboard with the row's Tab switches apps, and letting go of ⌥ lets ⌘ and ⌥ up")
  func heldOptionWithRowTab() throws {
    let (keys, sent) = stage()
    keys.start(input(sent))
    _ = keys.began(.test(leftOption, option))
    keys.row { $0.press(.tab, at: .zero, held: $1) }
    keys.row { $0.lift(.tab, at: .milliseconds(100), held: $1) }
    _ = keys.ended(.test(leftOption))
    #expect(try sent.all.contains(key(KeyCode.leftOption, down: false)))
    #expect(try sent.all.last == key(KeyCode.leftCommand, down: false))
  }

  @Test("the row's ⌘ tapped while ⌥ on a hardware keyboard holds the switcher leaves ⌘ up on the Mac once ⌥ lets go")
  func rowCommandDuringRemap() throws {
    let (keys, sent) = stage()
    keys.start(input(sent))
    _ = keys.began(.test(leftOption, option))
    keys.row { $0.press(.tab, at: .zero, held: $1) }
    keys.row { $0.lift(.tab, at: .milliseconds(100), held: $1) }
    keys.row { $0.press(.command, at: .milliseconds(200), held: $1) }
    keys.row { $0.lift(.command, at: .milliseconds(300), held: $1) }
    _ = keys.ended(.test(leftOption))
    #expect(try sent.all.last == key(KeyCode.leftCommand, down: false))
    #expect(keys.heldModifiers.isEmpty)
  }

  @Test("control stopping sends nothing more and stops the repeat")
  func stopSendsNothing() async throws {
    let clock = ManualClock()
    let (keys, sent) = stage(clock: clock)
    keys.start(input(sent))
    _ = keys.began(.test(a))
    await eventually { clock.sleeping == 1 }
    keys.stop()
    await eventually { clock.sleeping == 0 }
    #expect(keys.began(.test(a)) == .passOn)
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
    _ = keys.began(.test(leftOption, option))
    keys.sendCommand(KeyCode.tab)
    #expect(
      try sent.all == [
        key(KeyCode.leftOption, down: true, .option), key(KeyCode.leftOption, down: false),
        key(KeyCode.leftCommand, down: true, .command), key(KeyCode.tab, down: true, .command),
        key(KeyCode.tab, down: false, .command),
      ]
    )
    #expect(keys.ended(.test(tab, option)) == .handled)
    #expect(sent.all.count == 5)
  }

  @Test("with ⇧ latched on the row, the hardware control shortcut still gives control back, and none of it goes")
  func shortcutPastALatch() throws {
    let (keys, sent) = stage()
    keys.start(input(sent))
    keys.row { $0.press(.shift, at: .zero, held: $1) }
    keys.row { $0.lift(.shift, at: .milliseconds(100), held: $1) }
    _ = keys.began(.test(leftControl, control))
    _ = keys.began(.test(leftCommand, control | command))
    #expect(keys.began(.test(grave, control | command, "`")) == .toggle)
    #expect(keys.ended(.test(grave, control | command, "`")) == .handled)
    #expect(!sent.all.contains { if case .key(let key) = $0 { key.code == KeyCode.grave } else { false } })
  }

  @Test("the menu's Take Control chosen by its keys toggles once as control is taken, until its modifiers let go")
  func menuOnceAcrossTakeover() {
    let (keys, sent) = stage()
    _ = keys.began(.test(leftControl, control))
    _ = keys.began(.test(leftCommand, control | command))
    #expect(keys.menuToggles())
    keys.start(input(sent))
    #expect(!keys.menuToggles())
    keys.stop()
    #expect(!keys.menuToggles())
    _ = keys.ended(.test(leftCommand, control))
    _ = keys.began(.test(leftCommand, control | command))
    #expect(keys.menuToggles())
  }

  @Test("Spotlight chosen with the pointer while ⌃ is held goes as ⌘Space alone, ⌃ held again after it")
  func spotlightIsolated() throws {
    let (keys, sent) = stage()
    keys.start(input(sent))
    _ = keys.began(.test(leftControl, control))
    keys.sendCommand(KeyCode.space)
    #expect(
      try sent.all == [
        key(KeyCode.leftControl, down: true, .control), key(KeyCode.leftControl, down: false),
        key(KeyCode.leftCommand, down: true, .command), key(KeyCode.space, down: true, .command),
        key(KeyCode.space, down: false, .command), key(KeyCode.leftCommand, down: false),
        key(KeyCode.leftControl, down: true, .control),
      ]
    )
  }

  @Test(
    "a command chosen with right-hand ⌃ ⇧ ⌘ held lets ⇧ and ⌃ up by their own sides, then holds them again after it"
  )
  func commandIsolatedBySide() throws {
    let (keys, sent) = stage()
    keys.start(input(sent))
    _ = keys.began(.test(rightControl, control))
    _ = keys.began(.test(rightShift, control | shift))
    _ = keys.began(.test(rightCommand, control | shift | command))
    keys.sendCommand(KeyCode.space)
    let all: Modifiers = [.control, .shift, .command]
    #expect(
      try sent.all == [
        key(KeyCode.rightControl, down: true, .control), key(KeyCode.rightShift, down: true, [.control, .shift]),
        key(KeyCode.rightCommand, down: true, all), key(KeyCode.rightShift, down: false, [.control, .command]),
        key(KeyCode.rightControl, down: false, .command), key(KeyCode.space, down: true, .command),
        key(KeyCode.space, down: false, .command), key(KeyCode.rightControl, down: true, [.control, .command]),
        key(KeyCode.rightShift, down: true, all),
      ]
    )
  }

  @Test(
    "a shortcut of every modifier presses their left keys control, option, shift, command, and lets them up in turn"
  )
  func shortcutModifiersInOrder() throws {
    let (keys, sent) = stage()
    keys.start(input(sent))
    keys.run("z", with: [.command, .shift, .option, .control])
    let all: Modifiers = [.control, .option, .shift, .command]
    #expect(
      try sent.all == [
        key(KeyCode.leftControl, down: true, .control), key(KeyCode.leftOption, down: true, [.control, .option]),
        key(KeyCode.leftShift, down: true, [.control, .option, .shift]), key(KeyCode.leftCommand, down: true, all),
        .text(try #require(TypedText("z"))), key(KeyCode.leftCommand, down: false, [.control, .option, .shift]),
        key(KeyCode.leftShift, down: false, [.control, .option]), key(KeyCode.leftOption, down: false, .control),
        key(KeyCode.leftControl, down: false),
      ]
    )
  }

  @Test(
    "on a hardware keyboard control D, home and delete repeat while held, and command right goes once",
    arguments: [
      (0x07, 1 << 18, "d", KeyCode.d, Modifiers.control, true), (0x4A, 0, "", KeyCode.home, Modifiers(), true),
      (0x2A, 0, "", KeyCode.delete, Modifiers(), true), (0x4F, 1 << 20, "", KeyCode.right, Modifiers.command, false),
      (0x4F, 1 << 17, "", KeyCode.right, Modifiers.shift, true),
    ]
  )
  func hardwareTable(
    usage: Int,
    flags: Int,
    characters: String,
    code: UInt16,
    modifiers: Modifiers,
    repeats: Bool
  ) async throws {
    let clock = ManualClock()
    let (keys, sent) = stage(clock: clock)
    keys.start(input(sent))
    _ = keys.began(.test(usage, flags, characters))
    #expect(keys.repeats == repeats)
    let down = try key(code, down: true, modifiers)
    let up = try key(code, down: false, modifiers)
    if repeats {
      await twoRepeats(on: clock)
      _ = keys.ended(.test(usage, flags, characters))
      await eventually { clock.sleeping == 0 }
      #expect(sent.all == [down, down, down, up])
    } else {
      clock.advance(by: Self.twoRepeatsLater)
      _ = keys.ended(.test(usage, flags, characters))
      #expect(sent.all == [down, up])
    }
  }

  @Test("a hardware option tab remapped to command tab goes once however long it is held")
  func remappedGoesOnce() throws {
    let clock = ManualClock()
    let (keys, sent) = stage(clock: clock)
    keys.start(input(sent))
    _ = keys.began(.test(leftOption, option))
    _ = keys.began(.test(tab, option, "\t"))
    #expect(!keys.repeats)
    clock.advance(by: Self.twoRepeatsLater)
    _ = keys.ended(.test(tab, option, "\t"))
    _ = keys.ended(.test(leftOption))
    #expect(
      try sent.all == [
        key(KeyCode.leftOption, down: true, .option), key(KeyCode.leftOption, down: false),
        key(KeyCode.leftCommand, down: true, .command), key(KeyCode.tab, down: true, .command),
        key(KeyCode.tab, down: false, .command), key(KeyCode.leftCommand, down: false),
      ]
    )
  }

  @Test("⌘ let go just before the scene resigned tells the switch line, once a leaving")
  func switchLineFromCommand() {
    let (keys, _) = stage()
    _ = keys.began(.test(leftCommand, command, at: .milliseconds(1_000)))
    _ = keys.ended(.test(leftCommand, 0, at: .milliseconds(1_488)))
    keys.resigned(at: .milliseconds(1_500))
    #expect(keys.switchLine(shown: 0) == .appSwitcher)
    #expect(keys.switchLine(shown: 0) == nil)
  }

  @Test("once the view stops taking the keys, no modifier key held before goes down as control begins")
  func forgetsHeld() {
    let (keys, sent) = stage()
    _ = keys.began(.test(leftShift, shift))
    keys.forgetHeld()
    keys.start(input(sent))
    #expect(sent.all.isEmpty)
  }

  @Test("⌘. with ⌘ let go first still lets Esc up")
  func periodUpMatchesDown() throws {
    let (keys, sent) = stage()
    keys.start(input(sent))
    _ = keys.began(.test(leftCommand, command))
    _ = keys.began(.test(period, 0, MobileKeyCharacters.escape))
    _ = keys.ended(.test(leftCommand))
    _ = keys.ended(.test(period, 0, "."))
    let escapeUp = InputMessage.key(try #require(Key(code: KeyCode.escape, down: false, modifiers: [])))
    #expect(sent.all.contains(escapeUp))
  }

  // A control shortcut of two modifiers, ⌃⌘`, so a modifier let go first still leaves one held.
  private static let graveChord = ControlShortcut(
    keyCode: KeyCode.grave,
    character: "`",
    modifiers: [.control, .command]
  )

  @Test("a ⌘V that pasted comes up with everything held as the keys stop being followed, and its own up adds nothing")
  func forgetHeldLetsPastedVUp() throws {
    let (keys, sent) = stage()
    keys.start(input(sent))
    _ = keys.began(.test(leftCommand, command))
    #expect(keys.began(.test(v, command, "v")) == .passOn)
    _ = try #require(keys.paste())
    keys.forgetHeld()
    #expect(
      try sent.all == [
        key(KeyCode.leftCommand, down: true, .command), key(0x09, down: false, .command),
        key(KeyCode.leftCommand, down: false),
      ]
    )
    _ = keys.ended(.test(v, command, "v"))
    #expect(sent.all.count == 3)
  }

  @Test("a ⌘V gone on to the system that hasn't pasted as the keys stop being followed pastes as the menu's Paste")
  func forgetHeldBeforeThePaste() throws {
    let (keys, sent) = stage()
    keys.start(input(sent))
    #expect(keys.began(.test(v, command, "v")) == .passOn)
    keys.forgetHeld()
    let paste = try #require(keys.paste())
    #expect(try InputMessage.key(try #require(paste.up)) == key(0x09, down: false))
  }

  @Test("a ⌘V made with the row's ⌘ and a hardware V goes once and never repeats as raw ⌘Vs")
  func rowCommandVNeverRepeats() throws {
    let clock = ManualClock()
    let (keys, sent) = stage(clock: clock)
    keys.start(input(sent))
    keys.row { $0.press(.command, at: .zero, held: $1) }
    #expect(keys.began(.test(v, 0, "v")) == .handled)
    #expect(try sent.all.last == key(0x09, down: true, .command))
    #expect(!keys.repeats)
  }

  @Test("a hardware ⌘W held goes once and never repeats, while ⇧→ held still repeats")
  func commandChordsGoOnce() async throws {
    let clock = ManualClock()
    let (keys, sent) = stage(clock: clock)
    keys.start(input(sent))
    _ = keys.began(.test(leftCommand, command))
    _ = keys.began(.test(0x1A, command, "w"))
    #expect(!keys.repeats)
    _ = keys.ended(.test(0x1A, command, "w"))
    _ = keys.ended(.test(leftCommand))
    _ = keys.began(.test(leftShift, shift))
    _ = keys.began(.test(0x4F, shift))
    await eventually { clock.sleeping == 1 }
  }

  @Test("the row's Delete with ⌘ latched goes once, while the row's Delete alone still repeats")
  func rowCommandDeleteGoesOnce() async throws {
    let clock = ManualClock()
    let (keys, sent) = stage(clock: clock)
    keys.start(input(sent))
    keys.row { $0.press(.command, at: .zero, held: $1) }
    keys.row { $0.press(.delete, at: .milliseconds(100), held: $1) }
    #expect(!keys.repeats)
    keys.row { $0.lift(.delete, at: .milliseconds(200), held: $1) }
    keys.row { $0.lift(.command, at: .milliseconds(300), held: $1) }
    keys.row { $0.press(.delete, at: .seconds(2), held: $1) }
    await eventually { clock.sleeping == 1 }
  }

  @Test("a hardware keyboard going stops its key repeating, though the row still holds it")
  func keyboardGoneStopsItsRepeat() async {
    let clock = ManualClock()
    let (keys, sent) = stage(clock: clock)
    keys.start(input(sent))
    _ = keys.began(.test(0x28))
    await eventually { clock.sleeping == 1 }
    keys.row { $0.press(.returnKey, at: .zero, held: $1) }
    #expect(keys.repeats)
    keys.keyboardGone()
    await eventually { clock.sleeping == 0 }
  }

  @Test("the on-screen keyboard's Delete held with ⌘ locked on the row deletes once, never again and again")
  func commandDeleteGoesOnce() {
    let (keys, sent) = stage()
    keys.start(input(sent))
    keys.row { $0.press(.command, at: .zero, held: $1) }
    keys.row { $0.lift(.command, at: .milliseconds(50), held: $1) }
    keys.row { $0.press(.command, at: .milliseconds(100), held: $1) }
    keys.row { $0.lift(.command, at: .milliseconds(150), held: $1) }
    keys.typeDelete()
    keys.typeDelete()
    keys.typeDelete()
    let downs = sent.all.filter { message in
      if case .key(let key) = message { key.code == KeyCode.delete && key.down } else { false }
    }
    #expect(downs.count == 1)
  }

  @Test("a ⌘V's paste told twice before its up sends V down once")
  func pasteToldTwice() {
    let (keys, sent) = stage()
    keys.start(input(sent))
    _ = keys.began(.test(leftCommand, command))
    #expect(keys.began(.test(v, command, "v")) == .passOn)
    #expect(keys.paste() != nil)
    #expect(keys.paste() == nil)
  }

  // Past a held key's first repeat and its second, at macOS's own pace.
  private static let twoRepeatsLater = KeyRepeatPace.standard.delay + KeyRepeatPace.standard.interval

  // The key held goes again twice: each repeat is sent before the wait for the next begins.
  private func twoRepeats(on clock: ManualClock) async {
    await clock.until(asleep: KeyRepeatPace.standard.delay)
    clock.advance(by: KeyRepeatPace.standard.delay)
    await clock.until(asleep: KeyRepeatPace.standard.interval)
    clock.advance(by: KeyRepeatPace.standard.interval)
    await clock.until(asleep: KeyRepeatPace.standard.interval)
  }

  // Keys watching, with ⌃⌘` as the control shortcut and ⌥Tab remapped, and what reached the Mac.
  private func stage(clock: ManualClock = ManualClock()) -> (StageKeys, Recorder<InputMessage>) {
    (StageKeys(choice: { KeyboardChoice(shortcut: Self.graveChord) }, clock: clock), Recorder<InputMessage>())
  }

  private func input(_ sent: Recorder<InputMessage>) -> VisitInput {
    VisitInput(clipboard: .empty, send: { sent.record($0) })
  }

  private func key(_ code: UInt16, down: Bool, _ modifiers: Modifiers = []) throws -> InputMessage {
    .key(try #require(Key(code: code, down: down, modifiers: modifiers)))
  }
}
