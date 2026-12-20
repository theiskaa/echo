import EchoTestSupport
import Synchronization
import Testing

@testable import EchoLink

@Suite(.timeLimit(.minutes(1)))
struct FrameQueueTests {
  @Test("frames come out in the order they went in, and the queue says how many wait")
  func order() async {
    let queue = FrameQueue<Int>(startsAfresh: { _ in false })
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
    let queue = FrameQueue<Int>(startsAfresh: { _ in false })
    let reader = Task {
      var frames = queue.makeAsyncIterator()
      return await frames.next()
    }
    await eventually { queue.readerWaits }
    queue.put(7)
    #expect(await reader.value == 7)
    #expect(queue.count == 0)
    #expect(!queue.readerWaits)
  }

  @Test("a frame counts as outstanding until the reader comes back for the next, which tells it was passed on")
  func passedOn() async {
    let passed = Mutex(0)
    let queue = FrameQueue<Int>(startsAfresh: { _ in false }, passedOn: { passed.withLock { $0 += 1 } })
    queue.put(1)
    queue.put(2)
    #expect(queue.outstanding == 2)
    var frames = queue.makeAsyncIterator()
    _ = await frames.next()
    #expect(queue.count == 1)
    #expect(queue.outstanding == 2)
    #expect(passed.withLock { $0 } == 0)
    _ = await frames.next()
    #expect(queue.outstanding == 1)
    #expect(passed.withLock { $0 } == 1)
    queue.finish()
    _ = await frames.next()
    #expect(queue.outstanding == 0)
  }

  @Test("once finished, what waits is still read, then the end, and nothing more goes in")
  func finished() async {
    let queue = FrameQueue<Int>(startsAfresh: { _ in false })
    queue.put(1)
    queue.finish()
    queue.put(2)
    var frames = queue.makeAsyncIterator()
    #expect(await frames.next() == 1)
    #expect(await frames.next() == nil)
  }

  @Test("a reader whose task is cancelled while it waits hears the end, and no frame after goes to it")
  func cancelled() async {
    let queue = FrameQueue<Int>(startsAfresh: { _ in false })
    let reader = Task {
      var frames = queue.makeAsyncIterator()
      return await frames.next()
    }
    await eventually { queue.readerWaits }
    reader.cancel()
    #expect(await reader.value == nil)
    #expect(!queue.readerWaits)
    queue.put(1)
    #expect(queue.count == 1)
  }

  @Test("a reader whose task is cancelled hears the end though frames wait, rather than reading them")
  func cancelledLeavesWaiting() async {
    let queue = FrameQueue<Int>(startsAfresh: { _ in false })
    queue.put(1)
    queue.put(2)
    let reader = Task {
      withUnsafeCurrentTask { $0?.cancel() }
      var frames = queue.makeAsyncIterator()
      return await frames.next()
    }
    #expect(await reader.value == nil)
    #expect(queue.count == 2)
  }

  @Test("a frame that decodes alone takes the place of those waiting before it, which are counted as left out")
  func afresh() async {
    let queue = FrameQueue<Int>(startsAfresh: { $0 >= 10 })
    queue.put(1)
    queue.put(2)
    #expect(queue.put(10) == [1, 2])
    queue.put(3)
    #expect(queue.count == 2)
    #expect(queue.dropped == 2)
    var frames = queue.makeAsyncIterator()
    #expect(await frames.next() == 10)
    #expect(await frames.next() == 3)
  }

  @Test("a frame that doesn't decode alone never leaves out one before it, however many wait")
  func neverLeavesReferences() async {
    let queue = FrameQueue<Int>(startsAfresh: { $0 >= 10 })
    for frame in 1...5 {
      #expect(queue.put(frame).isEmpty)
    }
    #expect(queue.count == 5)
    #expect(queue.dropped == 0)
  }

  @Test("a frame already taken is never left out, as it is on its way")
  func takenStays() async {
    let queue = FrameQueue<Int>(startsAfresh: { $0 >= 10 })
    queue.put(1)
    var frames = queue.makeAsyncIterator()
    #expect(await frames.next() == 1)
    #expect(queue.put(10).isEmpty)
    #expect(await frames.next() == 10)
  }
}
