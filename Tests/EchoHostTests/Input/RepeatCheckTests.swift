import EchoWire
import Testing

@testable import EchoHost

struct RepeatCheckTests {
  @Test(
    "a lock lets go of every key as soon as the poster knows it, before the session hears of it, and keys sent locked count as none"
  )
  func lockAsThePosterKnows() throws {
    var check = RepeatCheck()
    let first = InputMessage.key(try #require(Key(code: 1, down: true, modifiers: [])))
    let second = InputMessage.key(try #require(Key(code: 2, down: true, modifiers: [])))
    let third = InputMessage.key(try #require(Key(code: 3, down: true, modifiers: [])))
    let reads = [
      check.posted(first),
      check.posted(second),
      check.posted(second, locked: true, locks: 1),
      check.posted(third, locked: false, locks: 1),
    ]
    #expect(reads == [true, false, false, true])
  }
}
