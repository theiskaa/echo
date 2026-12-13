import EchoLink
import Synchronization
import Testing

@Suite(.timeLimit(.minutes(1)))
struct FrameQueueTests {
  @Test("frames come out in the order they went in, and the queue says how many wait")
  func order() async {
    let queue = FrameQueue<Int>()
    queue.put(1)
    queue.put(2)
    queue.put(3)
    #expect(queue.count == 3)
    var frames = queue.makeAsyncIterator()
    #expect(await frames.next() == 1)
    #expect(queue.count == 2)
    #expect(await frames.next() == 2)
    #expect(await frames.next() == 3)
    #expect(queue.count == 0)
  }

  @Test("a reader waiting gets the next frame as it comes")
  func waitingReader() async {
    let queue = FrameQueue<Int>()
    let reader = Task {
      var frames = queue.makeAsyncIterator()
      return await frames.next()
    }
    await Task.yield()
    queue.put(7)
    #expect(await reader.value == 7)
    #expect(queue.count == 0)
  }

  @Test("each frame that waited and is taken is told, so the side that adds can make the next")
  func taken() async {
    let taken = Mutex(0)
    let queue = FrameQueue<Int> { taken.withLock { $0 += 1 } }
    queue.put(1)
    queue.put(2)
    var frames = queue.makeAsyncIterator()
    _ = await frames.next()
    _ = await frames.next()
    #expect(taken.withLock { $0 } == 2)
  }

  @Test("once finished, what waits is still read, then the end, and nothing more goes in")
  func finished() async {
    let queue = FrameQueue<Int>()
    queue.put(1)
    queue.finish()
    queue.put(2)
    var frames = queue.makeAsyncIterator()
    #expect(await frames.next() == 1)
    #expect(await frames.next() == nil)
  }

  @Test("a reader whose task is cancelled while it waits hears the end")
  func cancelled() async {
    let queue = FrameQueue<Int>()
    let reader = Task {
      var frames = queue.makeAsyncIterator()
      return await frames.next()
    }
    reader.cancel()
    #expect(await reader.value == nil)
  }
}
