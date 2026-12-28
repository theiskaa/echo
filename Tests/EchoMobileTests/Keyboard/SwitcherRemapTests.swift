import EchoFront
import EchoWire
import Testing

@testable import EchoMobile

struct SwitcherRemapTests {
  private let tab = KeyCode.tab
  private let space = KeyCode.space
  private let q = KeyCode.q
  private let a: UInt16 = 0
  private let right: UInt16 = 124
  private let leftOption = KeyCode.leftOption
  private let rightOption = KeyCode.rightOption
  private let leftCommand = KeyCode.leftCommand
  private let leftShift = KeyCode.leftShift

  @Test("⌥Tab sends ⌘Tab, and ⌥ held keeps the Mac's switcher open until ⌥ comes up")
  func optionTab() throws {
    var remaps = SwitcherRemap(isOn: true)
    #expect(remaps.key(try key(leftOption, true, .option)) == [try key(leftOption, true, .option)])
    let switched = remaps.key(try key(tab, true, .option))
    let command = try key(leftCommand, true, .command)
    #expect(switched == [try key(leftOption, false), command, try key(tab, true, .command)])
    #expect(remaps.key(try key(tab, false, .option)) == [try key(tab, false, .command)])
    #expect(remaps.key(try key(tab, true, .option)) == [try key(tab, true, .command)])
    #expect(remaps.key(try key(tab, false, .option)) == [try key(tab, false, .command)])
    #expect(remaps.key(try key(leftOption, false)) == [try key(leftCommand, false)])
    #expect(remaps.key(try key(tab, true)) == [try key(tab, true)])
  }

  @Test("⇧⌥Tab steps back")
  func shiftOptionTab() throws {
    var remaps = SwitcherRemap(isOn: true)
    _ = remaps.key(try key(leftShift, true, .shift))
    _ = remaps.key(try key(leftOption, true, [.shift, .option]))
    let switched = remaps.key(try key(tab, true, [.shift, .option]))
    let lifted = try key(leftOption, false, .shift)
    let command = try key(leftCommand, true, [.shift, .command])
    #expect(switched == [lifted, command, try key(tab, true, [.shift, .command])])
  }

  @Test("while remapped, every key goes with ⌘ in ⌥'s place, after ⌥Space as after ⌥Tab")
  func commandInPlace() throws {
    var remaps = SwitcherRemap(isOn: true)
    _ = remaps.key(try key(leftOption, true, .option))
    let spotlight = remaps.key(try key(space, true, .option))
    let command = try key(leftCommand, true, .command)
    #expect(spotlight == [try key(leftOption, false), command, try key(space, true, .command)])
    #expect(remaps.key(try key(q, true, .option)) == [try key(q, true, .command)])
    #expect(remaps.key(try key(right, true, .option)) == [try key(right, true, .command)])
    #expect(remaps.key(try key(leftShift, true, [.shift, .option])) == [try key(leftShift, true, [.shift, .command])])
  }

  @Test("⌥ with any other key before a remap goes as it is, and so does ⌃⌥Tab")
  func otherKeysUnchanged() throws {
    var remaps = SwitcherRemap(isOn: true)
    _ = remaps.key(try key(leftOption, true, .option))
    #expect(remaps.key(try key(a, true, .option)) == [try key(a, true, .option)])
    #expect(remaps.key(try key(a, false, .option)) == [try key(a, false, .option)])
    #expect(remaps.key(try key(tab, true, [.control, .option])) == [try key(tab, true, [.control, .option])])
  }

  @Test("with the remap off, ⌥Tab is ⌥Tab and ⌥Space is ⌥Space")
  func off() throws {
    var remaps = SwitcherRemap(isOn: false)
    _ = remaps.key(try key(leftOption, true, .option))
    #expect(remaps.key(try key(tab, true, .option)) == [try key(tab, true, .option)])
    #expect(remaps.key(try key(space, true, .option)) == [try key(space, true, .option)])
    #expect(remaps.key(try key(leftOption, false)) == [try key(leftOption, false)])
  }

  @Test("with both ⌥ keys held, each goes up before ⌘ goes down, and ⌘ comes up with the last of them")
  func bothOptions() throws {
    var remaps = SwitcherRemap(isOn: true)
    _ = remaps.key(try key(leftOption, true, .option))
    _ = remaps.key(try key(rightOption, true, .option))
    let switched = remaps.key(try key(tab, true, .option))
    let lifted = [try key(leftOption, false, .option), try key(rightOption, false)]
    #expect(switched == lifted + [try key(leftCommand, true, .command), try key(tab, true, .command)])
    #expect(remaps.key(try key(leftOption, false, .option)) == [])
    #expect(remaps.key(try key(rightOption, false)) == [try key(leftCommand, false)])
  }

  @Test("a left ⌘ or another ⌥ pressed during a remap isn't sent, as the Mac already holds the ⌘ in their place")
  func heldCommandKept() throws {
    var remaps = SwitcherRemap(isOn: true)
    _ = remaps.key(try key(leftOption, true, .option))
    _ = remaps.key(try key(tab, true, .option))
    #expect(remaps.key(try key(leftCommand, true, [.option, .command])) == [])
    #expect(remaps.key(try key(leftCommand, false, .option)) == [])
    #expect(remaps.key(try key(rightOption, true, .option)) == [])
    #expect(remaps.key(try key(rightOption, false, .option)) == [])
    #expect(remaps.key(try key(tab, true, .option)) == [try key(tab, true, .command)])
  }

  @Test("a let go ends a remap, and ⌥Tab after it starts afresh with no ⌥ to lift")
  func letGoResets() throws {
    var remaps = SwitcherRemap(isOn: true)
    _ = remaps.key(try key(leftOption, true, .option))
    _ = remaps.key(try key(tab, true, .option))
    remaps.letGo()
    let switched = remaps.key(try key(tab, true, .option))
    #expect(switched == [try key(leftCommand, true, .command), try key(tab, true, .command)])
    #expect(remaps.key(try key(leftOption, false)) == [try key(leftCommand, false)])
  }

  @Test("the keys row's ⌥ latched never makes a hardware keyboard's Space a remap")
  func rowOptionNeverRemaps() throws {
    var remaps = SwitcherRemap(isOn: true)
    _ = remaps.key(try key(leftOption, true, .option), fromKeyboard: false)
    #expect(remaps.key(try key(space, true, .option)) == [try key(space, true, .option)])
    #expect(remaps.key(try key(leftOption, false), fromKeyboard: false) == [try key(leftOption, false)])
  }

  @Test("a hardware keyboard that goes leaves the keys row's ⌥ latched, so Space on it once back is no remap")
  func rowOptionOutlivesTheKeyboard() throws {
    var remaps = SwitcherRemap(isOn: true)
    _ = remaps.key(try key(leftOption, true, .option), fromKeyboard: false)
    remaps.keyboardGone()
    #expect(remaps.key(try key(space, true, .option)) == [try key(space, true, .option)])
  }

  @Test("the keys row's ⌥ goes as its own through a remap, its up included, and the Mac's ⌘ comes up beside it")
  func rowOptionThroughRemap() throws {
    var remaps = SwitcherRemap(isOn: true)
    _ = remaps.key(try key(leftOption, true, .option), fromKeyboard: false)
    _ = remaps.key(try key(rightOption, true, .option))
    _ = remaps.key(try key(tab, true, .option), fromKeyboard: false)
    #expect(remaps.key(try key(rightOption, false, .option)) == [try key(leftCommand, false, .option)])
    #expect(remaps.key(try key(leftOption, false), fromKeyboard: false) == [try key(leftOption, false)])
  }

  @Test("the row's ⌥ let go during a remap comes up on the Mac with the Mac's ⌘")
  func rowOptionUpDuringRemap() throws {
    var remaps = SwitcherRemap(isOn: true)
    _ = remaps.key(try key(leftOption, true, .option), fromKeyboard: false)
    _ = remaps.key(try key(rightOption, true, .option))
    _ = remaps.key(try key(tab, true, .option), fromKeyboard: false)
    let rowUp = remaps.key(try key(leftOption, false, .option), fromKeyboard: false)
    #expect(rowUp == [try key(leftOption, false, .command)])
    #expect(remaps.key(try key(rightOption, false)) == [try key(leftCommand, false)])
  }

  @Test("Q's up during a remap goes with the modifiers held, so the next click keeps a ⇧ held")
  func quitUpKeepsShift() throws {
    var remaps = SwitcherRemap(isOn: true)
    _ = remaps.key(try key(leftShift, true, .shift))
    _ = remaps.key(try key(leftOption, true, [.shift, .option]))
    _ = remaps.key(try key(tab, true, [.shift, .option]))
    #expect(remaps.key(try key(q, true, [.shift, .option])) == [try key(q, true, .command)])
    #expect(remaps.key(try key(q, false, [.shift, .option])) == [try key(q, false, [.shift, .command])])
  }

  @Test("turning the remaps off during one still lets the Mac's ⌘ go as ⌥ comes up")
  func offDuringRemap() throws {
    var remaps = SwitcherRemap(isOn: true)
    _ = remaps.key(try key(leftOption, true, .option))
    _ = remaps.key(try key(tab, true, .option))
    remaps.isOn = false
    #expect(remaps.key(try key(leftOption, false)) == [try key(leftCommand, false)])
    #expect(remaps.key(try key(tab, true, .option)) == [try key(tab, true, .option)])
  }
}
