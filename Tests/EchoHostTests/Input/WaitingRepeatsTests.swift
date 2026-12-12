import EchoWire
import Testing

@testable import EchoHost

struct WaitingRepeatsTests {
  @Test("of the repeats queued behind a drop, only the newest goes, and none once the key's up is queued after them")
  func onlyTheNewestGoes() throws {
    var waiting = WaitingRepeats()
    let down = InputMessage.key(try #require(Key(code: 51, down: true, modifiers: [])))
    let up = InputMessage.key(try #require(Key(code: 51, down: false, modifiers: [])))
    #expect(waiting.queue(down) == nil)
    var repeats: [Int] = []
    for _ in 1...9 {
      repeats += [waiting.queue(down)].compactMap(\.self)
    }
    #expect(repeats.count == 9)
    let older = repeats.dropLast()
    #expect(older.allSatisfy { waiting.isStale($0, of: 51) })
    #expect(!waiting.isStale(try #require(repeats.last), of: 51))
    #expect(waiting.queue(up) == nil)
    #expect(waiting.isStale(try #require(repeats.last), of: 51))
  }

  @Test("another key's messages leave a repeat as it is, and a let go queued after it makes it stale")
  func otherKeysAndLetGo() throws {
    var waiting = WaitingRepeats()
    let down = InputMessage.key(try #require(Key(code: 51, down: true, modifiers: [])))
    let other = InputMessage.key(try #require(Key(code: 0, down: true, modifiers: [])))
    let otherUp = InputMessage.key(try #require(Key(code: 0, down: false, modifiers: [])))
    _ = waiting.queue(down)
    let queued = waiting.queue(down)
    let again = try #require(queued)
    _ = waiting.queue(other)
    _ = waiting.queue(otherUp)
    #expect(!waiting.isStale(again, of: 51))
    _ = waiting.queue(.letGo(LetGo()))
    #expect(waiting.isStale(again, of: 51))
    #expect(waiting.queue(down) == nil)
  }
}
