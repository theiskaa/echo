import EchoFront
import EchoHost
import EchoWire
import Testing

@testable import EchoApp

struct KeyChordHotKeysTests {
  @Test("the shortcuts macOS keeps are the listed ones that are on and name a key, each chord once, fn dropped on F5")
  func shortcuts() {
    let listed = [
      SymbolicHotKey(code: KeyCode.f, modifiers: [.control, .function], enabled: true),
      SymbolicHotKey(code: KeyCode.f, modifiers: [.control, .function], enabled: true),
      SymbolicHotKey(code: KeyCode.f5, modifiers: [.command, .function], enabled: true),
      SymbolicHotKey(code: KeyCode.q, modifiers: .command, enabled: false),
      SymbolicHotKey(code: nil, modifiers: .command, enabled: true),
    ]
    let kept: Set = [
      KeyChord(keyCode: KeyCode.f, modifiers: [.function, .control]),
      KeyChord(keyCode: KeyCode.f5, modifiers: .command),
    ]
    #expect(KeyChord.shortcuts(listed) == kept)
  }
}
