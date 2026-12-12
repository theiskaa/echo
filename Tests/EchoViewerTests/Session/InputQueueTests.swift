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
}
