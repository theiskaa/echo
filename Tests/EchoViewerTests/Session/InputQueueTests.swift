import EchoWire
import Testing

@testable import EchoViewer

struct InputQueueTests {
  @Test("a reader that waits is handed what is put next, and nothing is left waiting")
  func handsTheReader() throws {
    var queue = InputQueue<Int>()
    #expect(queue.read(as: 1, cancelled: false) == .wait)
    let key = InputMessage.key(try #require(Key(code: 1, down: true, modifiers: [])))
    #expect(queue.put(key) == 1)
    #expect(queue.read(as: 2, cancelled: false) == .wait)
  }

  @Test("a replacement goes to a reader that waits, and nothing put before it stays")
  func replacesForTheReader() throws {
    var queue = InputQueue<Int>()
    #expect(queue.read(as: 1, cancelled: false) == .wait)
    #expect(queue.replaceWaiting(with: .letGo(LetGo())) == 1)
    #expect(queue.read(as: 2, cancelled: false) == .wait)
  }

  @Test("closing tells the reader that waits, and nothing put after is taken")
  func closes() throws {
    var queue = InputQueue<Int>()
    #expect(queue.read(as: 1, cancelled: false) == .wait)
    #expect(queue.close() == 1)
    #expect(queue.put(.key(try #require(Key(code: 1, down: true, modifiers: [])))) == nil)
    #expect(queue.read(as: 2, cancelled: false) == .closed)
  }

  @Test("a reader whose task was cancelled is never kept waiting")
  func cancelled() {
    var queue = InputQueue<Int>()
    #expect(queue.read(as: 1, cancelled: true) == .closed)
  }

  @Test("a held key's repeat still waiting is dropped as a newer one or its key's up is put, and the up always goes")
  func repeatsNeverPileUp() throws {
    var queue = InputQueue<Int>()
    let down = InputMessage.key(try #require(Key(code: 4, down: true, modifiers: [])))
    let up = InputMessage.key(try #require(Key(code: 4, down: false, modifiers: [])))
    let other = InputMessage.key(try #require(Key(code: 5, down: true, modifiers: [])))
    #expect(queue.put(down) == nil)
    for _ in 1...15 {
      #expect(queue.put(down, isRepeat: true) == nil)
    }
    #expect(queue.put(other) == nil)
    #expect(Self.drain(&queue) == [down, down, other])
    var lifting = InputQueue<Int>()
    #expect(lifting.put(down) == nil)
    #expect(lifting.put(down, isRepeat: true) == nil)
    #expect(lifting.put(up) == nil)
    #expect(Self.drain(&lifting) == [down, up])
  }

  @Test("a let go drops every repeat still waiting, so none lands after it, and leaves the other keys as they were")
  func letGoDropsRepeats() throws {
    var queue = InputQueue<Int>()
    let down = InputMessage.key(try #require(Key(code: 51, down: true, modifiers: [])))
    let other = InputMessage.key(try #require(Key(code: 0, down: true, modifiers: [])))
    #expect(queue.put(down) == nil)
    #expect(queue.put(down, isRepeat: true) == nil)
    #expect(queue.put(other) == nil)
    #expect(queue.put(.letGo(LetGo())) == nil)
    #expect(Self.drain(&queue) == [down, other, .letGo(LetGo())])
  }

  // Everything waiting, in order.
  private static func drain(_ queue: inout InputQueue<Int>) -> [InputMessage] {
    var read: [InputMessage] = []
    while case .message(let message) = queue.read(as: 1, cancelled: false) {
      read.append(message)
    }
    return read
  }
}
