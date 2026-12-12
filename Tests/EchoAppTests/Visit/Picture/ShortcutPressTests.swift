import EchoFront
import Testing

@testable import EchoApp

struct ShortcutPressTests {
  @Test("the shortcut switches control once however long it is held")
  func once() {
    var press = ShortcutPress()
    let switches = [false, true, true].map { press.pressed(KeyCode.escape, isRepeat: $0) }
    #expect(switches == [true, false, false])
  }

  @Test("the shortcut's key never goes to the other Mac from its press to its key up, whatever its modifiers did")
  func staysHere() {
    var press = ShortcutPress()
    _ = press.pressed(KeyCode.escape, isRepeat: false)
    let repeated = press.sends(KeyCode.escape, down: true, isRepeat: true)
    let other = press.sends(KeyCode.c, down: true, isRepeat: false)
    let up = press.sends(KeyCode.escape, down: false, isRepeat: false)
    #expect(!repeated)
    #expect(other)
    #expect(!up)
  }

  @Test("once the shortcut's key came up, that key is the other Mac's again, and so is a fresh press of it")
  func afterwards() {
    var press = ShortcutPress()
    _ = press.pressed(KeyCode.escape, isRepeat: false)
    _ = press.sends(KeyCode.escape, down: false, isRepeat: false)
    let later = [true, false].map { press.sends(KeyCode.escape, down: $0, isRepeat: false) }
    #expect(later == [true, true])
    _ = press.pressed(KeyCode.escape, isRepeat: false)
    let fresh = [true, false].map { press.sends(KeyCode.escape, down: $0, isRepeat: false) }
    #expect(fresh == [true, true])
  }

  @Test("a repeat that looks like the shortcut, as Esc held before ⌘, never makes the key the shortcut's: its up goes")
  func repeatNeverOwns() {
    var press = ShortcutPress()
    let switches = press.pressed(KeyCode.escape, isRepeat: true)
    let up = press.sends(KeyCode.escape, down: false, isRepeat: false)
    #expect(!switches)
    #expect(up)
  }
}
