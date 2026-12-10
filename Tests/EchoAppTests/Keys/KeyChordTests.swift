import Carbon.HIToolbox
import EchoFront
import EchoHost
import EchoWire
import Testing

@testable import EchoApp

struct KeyChordTests {
  @Test(
    "macOS's own shortcuts read as chords: Carbon's bits, Fn dropped on a function key, a shortcut with no key none"
  )
  func carbon() {
    let fill = KeyChord.carbon(code: Int(KeyCode.f), modifiers: controlKey | Int(kEventKeyModifierFnMask))
    #expect(fill == KeyChord(keyCode: KeyCode.f, modifiers: [.function, .control]))
    let voiceOver = KeyChord.carbon(code: Int(KeyCode.f5), modifiers: cmdKey | Int(kEventKeyModifierFnMask))
    #expect(voiceOver == KeyChord(keyCode: KeyCode.f5, modifiers: .command))
    let all = KeyChord.carbon(code: Int(KeyCode.q), modifiers: cmdKey | shiftKey | optionKey)
    #expect(all == KeyChord(keyCode: KeyCode.q, modifiers: [.shift, .option, .command]))
    #expect(KeyChord.carbon(code: Int(UInt16.max), modifiers: cmdKey) == nil)
  }

  @Test("the shortcuts macOS keeps are the listed ones that are on and name a key, each chord once")
  func shortcuts() {
    let fn = Int(kEventKeyModifierFnMask)
    let listed = [
      SymbolicHotKey(code: Int(KeyCode.f), modifiers: controlKey | fn, enabled: true),
      SymbolicHotKey(code: Int(KeyCode.f), modifiers: controlKey | fn, enabled: true),
      SymbolicHotKey(code: Int(KeyCode.q), modifiers: cmdKey, enabled: false),
      SymbolicHotKey(code: Int(UInt16.max), modifiers: cmdKey, enabled: true),
    ]
    #expect(KeyChord.shortcuts(listed) == [KeyChord(keyCode: KeyCode.f, modifiers: [.function, .control])])
  }
}
