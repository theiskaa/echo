import EchoFront
import EchoWire
import Testing

@testable import EchoFront

struct CaretFollowTests {
  @Test("the person's pan or pinch pauses the caret until the next key")
  func handPauses() {
    var follow = CaretFollow()
    follow.typed(at: .seconds(1))
    #expect(follow.follows(at: .seconds(1)))
    follow.handMoved()
    #expect(!follow.follows(at: .seconds(2)))
    follow.typed(at: .seconds(3))
    #expect(follow.follows(at: .seconds(3)))
  }

  @Test("a caret is followed only for a moment after a key")
  func followsForAMoment() {
    var follow = CaretFollow()
    #expect(!follow.follows(at: .seconds(10)))
    follow.typed(at: .seconds(10))
    #expect(!follow.follows(at: .seconds(10) + CaretFollow.typingWindow))
  }

  @Test("the keyboard come up follows the caret for a moment after")
  func keyboardCame() {
    var follow = CaretFollow()
    follow.keyboardCame(at: .seconds(10))
    #expect(follow.follows(at: .seconds(11)))
    #expect(!follow.follows(at: .seconds(10) + CaretFollow.typingWindow))
  }

  @Test("the keyboard brought up ends the pause of the pointer moved to a field, but not of the person's hand")
  func keyboardEndsThePointersPause() {
    var follow = CaretFollow()
    follow.pointerMoved()
    #expect(!follow.allows(at: .seconds(10)))
    follow.keyboardCame(at: .seconds(10))
    #expect(follow.follows(at: .seconds(10)))
    follow.handMoved()
    follow.pointerMoved()
    follow.keyboardCame(at: .seconds(20))
    #expect(!follow.follows(at: .seconds(20)))
  }

  // Where Codex 0.179.0 left its hidden cursor, in milliseconds, columns and rows, as its question's list opened with
  // ⇧← while its timer ran, and ↓ went twice.
  private static let list: [(at: Int, column: UInt16, row: UInt16)] = [
    (494, 41, 48), (769, 1, 36), (1180, 12, 36), (1249, 1, 36), (2181, 12, 36), (2770, 1, 36), (3178, 12, 36),
    (3244, 1, 36), (4186, 12, 36), (4770, 1, 36), (5179, 12, 36), (5250, 1, 36), (6210, 34, 36), (6763, 1, 36),
    (7208, 13, 36), (7241, 1, 36), (8200, 13, 36), (8753, 1, 36), (9199, 13, 36), (9234, 1, 36), (10005, 178, 44),
    (10178, 13, 36), (10761, 1, 36), (11204, 13, 36), (11239, 1, 36), (11526, 178, 45), (11627, 1, 36),
    (12180, 13, 36), (12763, 1, 36),
  ]

  @Test("a list whose timer moves its hidden cursor is not followed, nor as its arrows are pressed")
  func listNotFollowed() throws {
    var follow = CaretFollow()
    var keys = [(460, KeyCode.left), (9990, KeyCode.down), (11510, KeyCode.down)]
    var followed: [Int] = []
    follow.heard(Region(x: 200, y: 4600, width: 100, height: 100), turn: 0, at: .zero)
    for (at, column, row) in Self.list {
      while let (pressed, code) = keys.first, pressed <= at {
        follow.sent(.key(try key(code, [])), held: [], at: .milliseconds(pressed))
        keys.removeFirst()
      }
      let caret = Region(x: column * 100, y: row * 100, width: 100, height: 100)
      follow.heard(caret, turn: 0, at: .milliseconds(at))
      if follow.follows(at: .milliseconds(at)) {
        followed.append(at)
      }
    }
    #expect(followed == [494, 769])
  }

  @Test("a caret that moves within the echo of a key, or as focus is newly placed, did not move by itself")
  func ownMoves() throws {
    var follow = CaretFollow()
    for step in 0..<20 {
      let now = Duration.seconds(step)
      let told = now + CaretFollow.echo - .milliseconds(1)
      follow.sent(.text(try #require(TypedText("a"))), held: [], at: now)
      let caret = Region(x: UInt16(step * 100), y: 0, width: 10, height: 10)
      follow.heard(caret, turn: 0, at: told)
      #expect(follow.follows(at: told))
    }
    follow.heard(Region(x: 9000, y: 9000, width: 10, height: 10), turn: 1, at: .seconds(60))
    #expect(!follow.strays(at: .seconds(60)))
  }

  @Test("a caret the app moved is followed again once it has stood still")
  func calmAgain() throws {
    var follow = CaretFollow()
    follow.heard(Region(x: 0, y: 0, width: 10, height: 10), turn: 0, at: .seconds(1))
    follow.heard(Region(x: 0, y: 900, width: 10, height: 10), turn: 0, at: .seconds(5))
    #expect(follow.strays(at: .seconds(5)))
    let later = Duration.seconds(5) + CaretFollow.calm
    follow.sent(.text(try #require(TypedText("a"))), held: [], at: later)
    #expect(follow.follows(at: later))
  }

  @Test("a paste goes on following as typing does, and a shortcut's caret is followed without ending a pause")
  func pasteAndShortcuts() throws {
    let pasteKey = try key(KeyCode.v, .command)
    var pasting = CaretFollow()
    pasting.handMoved()
    pasting.sent(.key(pasteKey), held: .command, at: .seconds(10))
    #expect(pasting.follows(at: .seconds(10)))
    for shortcut in [InputMessage.key(try key(0, .control)), .text(try #require(TypedText("a")))] {
      var follow = CaretFollow()
      follow.sent(shortcut, held: .control, at: .seconds(10))
      #expect(follow.follows(at: .seconds(10)))
      follow.handMoved()
      follow.sent(shortcut, held: .control, at: .seconds(11))
      #expect(!follow.follows(at: .seconds(11)))
    }
  }

  // A key going down with `modifiers`.
  private func key(_ code: UInt16, _ modifiers: Modifiers) throws -> Key {
    try #require(Key(code: code, down: true, modifiers: modifiers))
  }

  @Test("characters, Delete, Return, arrows and their ⌘ or ⌥ moves are typing; shortcuts and modifiers alone are not")
  func typing() throws {
    let letter = try #require(TypedText("a"))
    #expect(CaretFollow.isTyping(.key(try key(0, [])), held: []))
    #expect(CaretFollow.isTyping(.key(try key(0, .shift)), held: .shift))
    #expect(CaretFollow.isTyping(.key(try key(KeyCode.left, .command)), held: .command))
    #expect(CaretFollow.isTyping(.key(try key(KeyCode.delete, .option)), held: .option))
    #expect(CaretFollow.isTyping(.key(try key(KeyCode.returnKey, [])), held: []))
    #expect(CaretFollow.isTyping(.text(letter), held: []))
    #expect(!CaretFollow.isTyping(.key(try key(KeyCode.c, .command)), held: .command))
    #expect(!CaretFollow.isTyping(.key(try key(KeyCode.v, .control)), held: .control))
    #expect(!CaretFollow.isTyping(.key(try key(KeyCode.leftCommand, .command)), held: .command))
    #expect(!CaretFollow.isTyping(.key(try #require(Key(code: 0, down: false, modifiers: []))), held: []))
    #expect(!CaretFollow.isTyping(.text(letter), held: .command))
    #expect(CaretFollow.isTyping(.key(try key(KeyCode.tab, [])), held: []))
    #expect(!CaretFollow.isTyping(.key(try key(KeyCode.tab, .command)), held: .command))
  }
}
