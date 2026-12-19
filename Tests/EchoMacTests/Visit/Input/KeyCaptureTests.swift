import ApplicationServices
import CoreGraphics
import EchoFront
import EchoLink
import EchoWire
import Testing

@testable import EchoMac

// On the main actor, as the tap is: it reads characters through AppKit.
@MainActor
struct KeyCaptureTests {
  private let controlC = ControlShortcut(keyCode: 8, character: "c", modifiers: [.control, .option])

  @Test("⌘Tab is caught and sent to the shared Mac, with exactly its modifier")
  func commandTab() throws {
    let event = try key(48, flags: .maskCommand)
    let key = try #require(Key(code: 48, down: true, modifiers: .command))
    #expect(decide(.keyDown, event, everything: true) == .send(key, isPaste: false))
  }

  @Test("⌘V is marked as the paste, so what was copied here goes ahead of it")
  func paste() throws {
    let event = try key(9, flags: .maskCommand)
    let key = try #require(Key(code: 9, down: true, modifiers: .command))
    #expect(decide(.keyDown, event, everything: true) == .send(key, isPaste: true))
    event.type = .keyUp
    let up = try #require(Key(code: 9, down: false, modifiers: .command))
    #expect(decide(.keyUp, event, everything: true) == .send(up, isPaste: false))
  }

  @Test("the control shortcut stays this Mac's, with Caps Lock on too; with another modifier or none it goes on")
  func takeBack() throws {
    #expect(decide(.keyDown, try key(53, flags: [.maskCommand, .maskAlphaShift]), everything: true) == .toggle)
    let escape = try #require(Key(code: 53, down: true, modifiers: []))
    #expect(decide(.keyDown, try key(53, flags: []), everything: true) == .send(escape, isPaste: false))
    #expect(decide(.keyDown, try key(53, flags: [.maskCommand, .maskAlternate]), everything: false) == .pass)
  }

  @Test("a chosen shortcut takes control, and ⌘Esc is then the other Mac's like any key")
  func chosenShortcut() throws {
    var press = ShortcutPress()
    let pressed = try key(8, flags: [.maskControl, .maskAlternate])
    #expect(KeyCapture.decide(.keyDown, pressed, everything: true, shortcut: controlC, press: &press) == .toggle)
    let escape = try key(53, flags: .maskCommand)
    let sent = try #require(Key(code: 53, down: true, modifiers: .command))
    let decision = KeyCapture.decide(.keyDown, escape, everything: true, shortcut: controlC, press: &press)
    #expect(decision == .send(sent, isPaste: false))
  }

  @Test("a key Echo posted itself, as when this Mac views itself, is never caught again")
  func ownPost() throws {
    let event = try key(0, flags: [])
    event.setIntegerValueField(.eventSourceUserData, value: InputTag.value)
    #expect(decide(.keyDown, event, everything: true) == .pass)
  }

  @Test("a key meant for another app's panel goes to it, and is offered to the shared Mac, down and up")
  func otherApp() throws {
    let event = try key(51, flags: [])
    event.setIntegerValueField(.eventTargetUnixProcessID, value: 1)
    let down = try #require(Key(code: 51, down: true, modifiers: []))
    #expect(decide(.keyDown, event, everything: true) == .passSend(down))
    event.type = .keyUp
    let up = try #require(Key(code: 51, down: false, modifiers: []))
    #expect(decide(.keyUp, event, everything: true) == .passSend(up))
  }

  @Test("with only the control shortcut caught, a key or modifier let go in another app's panel is still offered")
  func otherAppShortcutOnly() throws {
    let event = try key(51, flags: [])
    event.setIntegerValueField(.eventTargetUnixProcessID, value: 1)
    event.type = .keyUp
    let up = try #require(Key(code: 51, down: false, modifiers: []))
    #expect(decide(.keyUp, event, everything: false) == .passSend(up))
    let shift = try key(56, flags: [])
    shift.setIntegerValueField(.eventTargetUnixProcessID, value: 1)
    let shiftUp = try #require(Key(code: 56, down: false, modifiers: []))
    #expect(decide(.flagsChanged, shift, everything: false) == .passSend(shiftUp))
  }

  @Test("a key caught going down whose up goes to another app's panel still comes up on the shared Mac")
  func caughtDownForeignUp() throws {
    let event = try key(51, flags: [])
    let down = try #require(Key(code: 51, down: true, modifiers: []))
    #expect(decide(.keyDown, event, everything: true) == .send(down, isPaste: false))
    event.type = .keyUp
    event.setIntegerValueField(.eventTargetUnixProcessID, value: 1)
    let up = try #require(Key(code: 51, down: false, modifiers: []))
    #expect(decide(.keyUp, event, everything: true) == .passSend(up))
  }

  @Test("a modifier let go in another app's panel comes up on the shared Mac, which stops a key repeating with it")
  func foreignModifierUp() throws {
    let event = try key(58, flags: [])
    event.setIntegerValueField(.eventTargetUnixProcessID, value: 1)
    let up = try #require(Key(code: 58, down: false, modifiers: []))
    #expect(decide(.flagsChanged, event, everything: true) == .passSend(up))
  }

  @Test("the shortcut's key coming up in another app's panel is no longer held, so its next press is its own")
  func shortcutUpElsewhere() throws {
    var press = ShortcutPress()
    let event = try key(53, flags: .maskCommand)
    #expect(KeyCapture.decide(.keyDown, event, everything: true, shortcut: .standard, press: &press) == .toggle)
    event.type = .keyUp
    event.setIntegerValueField(.eventTargetUnixProcessID, value: 1)
    #expect(KeyCapture.decide(.keyUp, event, everything: true, shortcut: .standard, press: &press) == .passLift(53))
    #expect(!press.isHeld)
  }

  @Test("a modifier key going down is sent as itself, and a tap macOS turned off is turned back on")
  func modifierAndTimeout() throws {
    // Command, with the device-dependent bit of the left Command key.
    let event = try key(55, flags: CGEventFlags(rawValue: CGEventFlags.maskCommand.rawValue | 0x08))
    let key = try #require(Key(code: 55, down: true, modifiers: .command))
    #expect(decide(.flagsChanged, event, everything: true) == .send(key, isPaste: false))
    #expect(decide(.tapDisabledByTimeout, event, everything: true) == .resume)
  }

  @Test("the shortcut switches once as it goes down; its repeats and its key up are swallowed")
  func toggleOnce() throws {
    var press = ShortcutPress()
    let event = try key(53, flags: .maskCommand)
    #expect(KeyCapture.decide(.keyDown, event, everything: false, shortcut: .standard, press: &press) == .toggle)
    event.setIntegerValueField(.keyboardEventAutorepeat, value: 1)
    #expect(KeyCapture.decide(.keyDown, event, everything: false, shortcut: .standard, press: &press) == .swallow)
    #expect(KeyCapture.decide(.keyUp, event, everything: false, shortcut: .standard, press: &press) == .lift(53))
  }

  @Test("Esc held, then ⌘: its repeats never switch control and its up still goes, so nothing repeats it after")
  func keyBeforeModifierStaysItsOwn() throws {
    var press = ShortcutPress()
    let escape = try key(53, flags: [])
    let down = try #require(Key(code: 53, down: true, modifiers: []))
    #expect(
      KeyCapture.decide(.keyDown, escape, everything: true, shortcut: .standard, press: &press)
        == .send(down, isPaste: false)
    )
    let repeated = try key(53, flags: .maskCommand)
    repeated.setIntegerValueField(.keyboardEventAutorepeat, value: 1)
    #expect(KeyCapture.decide(.keyDown, repeated, everything: true, shortcut: .standard, press: &press) == .swallow)
    let lifted = try key(53, flags: .maskCommand)
    lifted.type = .keyUp
    let up = try #require(Key(code: 53, down: false, modifiers: .command))
    #expect(
      KeyCapture.decide(.keyUp, lifted, everything: true, shortcut: .standard, press: &press)
        == .send(up, isPaste: false)
    )
  }

  @Test("the shortcut's key up never reaches the other Mac though its modifiers were let go first; a new press does")
  func keyUpAfterModifiers() throws {
    var press = ShortcutPress()
    let pressed = try key(8, flags: [.maskControl, .maskAlternate])
    #expect(KeyCapture.decide(.keyDown, pressed, everything: true, shortcut: controlC, press: &press) == .toggle)
    let bare = try key(8, flags: [])
    bare.type = .keyUp
    #expect(KeyCapture.decide(.keyUp, bare, everything: true, shortcut: controlC, press: &press) == .lift(8))
    bare.type = .keyDown
    let down = try #require(Key(code: 8, down: true, modifiers: []))
    let decision = KeyCapture.decide(.keyDown, bare, everything: true, shortcut: controlC, press: &press)
    #expect(decision == .send(down, isPaste: false))
  }

  @Test("⌘Esc taking control, every key caught after it: ⌘ let go first, then Esc, switches once and Esc never goes")
  func takeOverCommandFirst() throws {
    var press = ShortcutPress()
    let pressed = try key(53, flags: .maskCommand)
    #expect(KeyCapture.decide(.keyDown, pressed, everything: false, shortcut: .standard, press: &press) == .toggle)
    pressed.setIntegerValueField(.keyboardEventAutorepeat, value: 1)
    #expect(KeyCapture.decide(.keyDown, pressed, everything: true, shortcut: .standard, press: &press) == .swallow)
    let command = try key(55, flags: [])
    let commandUp = try #require(Key(code: 55, down: false, modifiers: []))
    let decision = KeyCapture.decide(.flagsChanged, command, everything: true, shortcut: .standard, press: &press)
    #expect(decision == .send(commandUp, isPaste: false))
    let escape = try key(53, flags: [])
    escape.type = .keyUp
    #expect(KeyCapture.decide(.keyUp, escape, everything: true, shortcut: .standard, press: &press) == .lift(53))
    #expect(!press.isHeld)
  }

  // The key held stays the shortcut's until its own up, whatever is pressed meanwhile and whatever the shortcut became:
  // its down never went to the other Mac, so neither does its up, in Echo or in another app's panel.
  @Test(
    "⌘Esc held as the shortcut becomes ⌃⌥C stays this Mac's through a plain C, so its up lifts here, in Echo or not",
    arguments: [false, true]
  )
  func heldThroughShortcutChange(liftedElsewhere: Bool) throws {
    var press = ShortcutPress()
    let escape = try key(53, flags: .maskCommand)
    #expect(KeyCapture.decide(.keyDown, escape, everything: true, shortcut: .standard, press: &press) == .toggle)
    let plainC = try key(8, flags: [])
    let sent = try #require(Key(code: 8, down: true, modifiers: []))
    #expect(
      KeyCapture.decide(.keyDown, plainC, everything: true, shortcut: controlC, press: &press)
        == .send(sent, isPaste: false)
    )
    #expect(press.isHeld)
    let lifted = try key(53, flags: [])
    lifted.type = .keyUp
    if liftedElsewhere {
      lifted.setIntegerValueField(.eventTargetUnixProcessID, value: 1)
    }
    let decision = KeyCapture.decide(.keyUp, lifted, everything: true, shortcut: controlC, press: &press)
    #expect(decision == (liftedElsewhere ? .passLift(53) : .lift(53)))
    #expect(!press.isHeld)
  }

  @Test("held down after its modifiers are let go, the shortcut's key repeats here, never to the other Mac")
  func repeatAfterModifiers() throws {
    var press = ShortcutPress()
    let pressed = try key(8, flags: [.maskControl, .maskAlternate])
    #expect(KeyCapture.decide(.keyDown, pressed, everything: true, shortcut: controlC, press: &press) == .toggle)
    let repeated = try key(8, flags: [])
    repeated.setIntegerValueField(.keyboardEventAutorepeat, value: 1)
    #expect(KeyCapture.decide(.keyDown, repeated, everything: true, shortcut: controlC, press: &press) == .swallow)
  }

  @Test(
    "the shortcut's key whose up was missed is its own at its next bare press, down and up, and the next one switches"
  )
  func missedUpThenBarePress() throws {
    var press = ShortcutPress()
    let pressed = try key(8, flags: [.maskControl, .maskAlternate])
    #expect(KeyCapture.decide(.keyDown, pressed, everything: true, shortcut: controlC, press: &press) == .toggle)
    let bare = try key(8, flags: [])
    let down = try #require(Key(code: 8, down: true, modifiers: []))
    #expect(
      KeyCapture.decide(.keyDown, bare, everything: true, shortcut: controlC, press: &press)
        == .send(down, isPaste: false)
    )
    #expect(!press.isHeld)
    bare.type = .keyUp
    let up = try #require(Key(code: 8, down: false, modifiers: []))
    #expect(
      KeyCapture.decide(.keyUp, bare, everything: true, shortcut: controlC, press: &press) == .send(up, isPaste: false)
    )
    #expect(KeyCapture.decide(.keyDown, pressed, everything: true, shortcut: controlC, press: &press) == .toggle)
    #expect(press.isHeld)
  }

  @Test("the shortcut's key repeating in another app's panel stays held, so its up here is still lifted here")
  func foreignRepeatKeepsHeld() throws {
    var press = ShortcutPress()
    let event = try key(53, flags: .maskCommand)
    #expect(KeyCapture.decide(.keyDown, event, everything: false, shortcut: .standard, press: &press) == .toggle)
    let elsewhere = try key(53, flags: .maskCommand)
    elsewhere.setIntegerValueField(.eventTargetUnixProcessID, value: 1)
    elsewhere.setIntegerValueField(.keyboardEventAutorepeat, value: 1)
    let down = try #require(Key(code: 53, down: true, modifiers: .command))
    #expect(
      KeyCapture.decide(.keyDown, elsewhere, everything: true, shortcut: .standard, press: &press) == .passSend(down)
    )
    #expect(press.isHeld)
    event.type = .keyUp
    #expect(KeyCapture.decide(.keyUp, event, everything: true, shortcut: .standard, press: &press) == .lift(53))
    #expect(!press.isHeld)
  }

  @Test("while watching, a repeat of the shortcut's key goes on to this Mac unless the key is the shortcut's")
  func watchingRepeats() throws {
    var press = ShortcutPress()
    let repeated = try key(53, flags: .maskCommand)
    repeated.setIntegerValueField(.keyboardEventAutorepeat, value: 1)
    #expect(KeyCapture.decide(.keyDown, repeated, everything: false, shortcut: .standard, press: &press) == .pass)
    let pressed = try key(53, flags: .maskCommand)
    #expect(KeyCapture.decide(.keyDown, pressed, everything: false, shortcut: .standard, press: &press) == .toggle)
    #expect(KeyCapture.decide(.keyDown, repeated, everything: false, shortcut: .standard, press: &press) == .swallow)
  }

  @Test("a key this Mac marked as a repeat never goes to the shared Mac, whose pace makes the repeats there")
  func ownRepeatSwallowed() throws {
    let event = try key(51, flags: [])
    let down = try #require(Key(code: 51, down: true, modifiers: []))
    #expect(decide(.keyDown, event, everything: true) == .send(down, isPaste: false))
    event.setIntegerValueField(.keyboardEventAutorepeat, value: 1)
    #expect(decide(.keyDown, event, everything: true) == .swallow)
  }

  @Test("while watching, the shortcut's key alone goes on to this Mac, down and up")
  func bareKeyWatching() throws {
    var press = ShortcutPress()
    let bare = try key(8, flags: [])
    #expect(KeyCapture.decide(.keyDown, bare, everything: false, shortcut: controlC, press: &press) == .pass)
    bare.type = .keyUp
    #expect(KeyCapture.decide(.keyUp, bare, everything: false, shortcut: controlC, press: &press) == .pass)
  }

  // Needs Accessibility for the test runner: without it no tap can be made at all.
  @Test(
    "with Accessibility turned off during a visit, the capture stops catching keys",
    .enabled(if: AXIsProcessTrusted())
  )
  func accessibilityOff() throws {
    var allowed = true
    let capture = KeyCapture(isAllowed: { allowed }, shortcut: { .standard }, onKey: { _, _ in }, onToggle: {})
    capture.start(everything: false)
    try #require(capture.isCatching)
    allowed = false
    capture.start(everything: false)
    #expect(!capture.isCatching)
  }

  @Test("a tap macOS turned off and turned back on lets go of what was held, as ups went to this Mac meanwhile")
  func resumeLetsGo() {
    var resumed = 0
    let capture = KeyCapture(
      isAllowed: { false },
      shortcut: { .standard },
      onKey: { _, _ in },
      onToggle: {},
      onResume: { resumed += 1 }
    )
    capture.resume()
    #expect(resumed == 1)
  }

  @Test("while watching, every key but the shortcut goes on as usual")
  func watchingPassesTheRest() throws {
    #expect(decide(.keyDown, try key(48, flags: .maskCommand), everything: false) == .pass)
  }

  @Test("⌃⌘K opens the palette while every key goes to the other Mac, once, and ⌘K still goes there")
  func paletteWhileControlling() throws {
    var press = ShortcutPress()
    let palette = try key(CGKeyCode(KeyCode.k), flags: [.maskControl, .maskCommand])
    #expect(KeyCapture.decide(.keyDown, palette, everything: true, shortcut: .standard, press: &press) == .palette)
    palette.setIntegerValueField(.keyboardEventAutorepeat, value: 1)
    #expect(KeyCapture.decide(.keyDown, palette, everything: true, shortcut: .standard, press: &press) == .swallow)
    palette.type = .keyUp
    let up = KeyCapture.decide(.keyUp, palette, everything: true, shortcut: .standard, press: &press)
    #expect(up == .lift(KeyCode.k))
    let command = try #require(Key(code: KeyCode.k, down: true, modifiers: .command))
    let k = try key(CGKeyCode(KeyCode.k), flags: .maskCommand)
    #expect(decide(.keyDown, k, everything: true) == .send(command, isPaste: false))
  }

  @Test("with only the control shortcut caught, ⌃⌘K is left to the picture or the menu")
  func paletteLeftWhileWatching() throws {
    let palette = try key(CGKeyCode(KeyCode.k), flags: [.maskControl, .maskCommand])
    #expect(decide(.keyDown, palette, everything: false) == .pass)
  }

  private func key(_ code: CGKeyCode, flags: CGEventFlags) throws -> CGEvent {
    let event = try #require(CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: true))
    event.flags = flags
    return event
  }

  // One event with ⌘Esc as the shortcut, nothing of it held before.
  private func decide(_ type: CGEventType, _ event: CGEvent, everything: Bool) -> KeyCapture.Decision {
    var press = ShortcutPress()
    return KeyCapture.decide(type, event, everything: everything, shortcut: .standard, press: &press)
  }
}
