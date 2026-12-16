import EchoWire
import Testing

@testable import EchoHost

struct WaitingRepeatsTests {
  @Test("of the repeats queued behind a drop, only the newest goes, and none once the key's up is queued after them")
  func onlyTheNewestGoes() throws {
    var waiting = WaitingRepeats()
    let down = InputMessage.key(try #require(Key(code: 51, down: true, modifiers: [])))
    let up = InputMessage.key(try #require(Key(code: 51, down: false, modifiers: [])))
    let queuedFirst = waiting.queue(down)
    let first = try #require(queuedFirst)
    #expect(!first.isRepeat)
    var repeats: [WaitingRepeats.Ticket] = []
    for _ in 1...9 {
      repeats += [waiting.queue(down)].compactMap(\.self)
    }
    let allRepeats = repeats.allSatisfy(\.isRepeat)
    #expect(allRepeats)
    let older = repeats.dropLast()
    #expect(older.allSatisfy { waiting.isStale($0, of: 51) })
    let newest = try #require(repeats.last)
    #expect(!waiting.isStale(newest, of: 51))
    let queuedUp = waiting.queue(up)
    let lifted = try #require(queuedUp)
    #expect(waiting.isStale(newest, of: 51))
    #expect(!waiting.isStale(first, of: 51))
    #expect(!waiting.isStale(lifted, of: 51))
  }

  @Test("another key's messages leave a repeat as it is, and a let go queued after them makes every key stale")
  func otherKeysAndLetGo() throws {
    var waiting = WaitingRepeats()
    let down = InputMessage.key(try #require(Key(code: 51, down: true, modifiers: [])))
    let other = InputMessage.key(try #require(Key(code: 0, down: true, modifiers: [])))
    let queuedFirst = waiting.queue(down)
    let first = try #require(queuedFirst)
    let queuedAgain = waiting.queue(down)
    let again = try #require(queuedAgain)
    let queuedOther = waiting.queue(other)
    let otherDown = try #require(queuedOther)
    #expect(!waiting.isStale(again, of: 51))
    _ = waiting.queue(.letGo(LetGo()))
    let stale = [(first, 51), (again, 51), (otherDown, 0)].map { waiting.isStale($0.0, of: UInt16($0.1)) }
    #expect(stale == [true, true, true])
    let queuedFresh = waiting.queue(down)
    let fresh = try #require(queuedFresh)
    #expect(!fresh.isRepeat)
  }

  @Test("a drop queued before the session ends, a let go or a lock is cut with everything else, and one after isn't")
  func dropsCut() {
    for cut in [{ (waiting: inout WaitingRepeats) in waiting.cut() }, { $0.lock(true) }] {
      var waiting = WaitingRepeats()
      let queued = waiting.queueOther()
      #expect(!waiting.isStale(queued))
      cut(&waiting)
      #expect(waiting.isStale(queued))
      waiting.lock(false)
      #expect(!waiting.isStale(waiting.queueOther()))
    }
  }
}
