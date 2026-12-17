import EchoTestSupport
import Foundation
import Testing

@testable import EchoViewer

extension TransferQueueTests {
  @Test("files asked to be kept wait until the session knows whether the Mac keeps them, and again on the next session")
  func keptWaitsForTheAnswer() {
    var queue = TransferQueue()
    let woken = Recorder<Bool>()
    _ = queue.serve { woken.record(true) }
    var kept = FileDrop(files: [URL(filePath: "/d/a.txt")], x: 1, y: 2)
    kept.kept = true
    _ = queue.add(kept)
    _ = queue.add(kept)
    #expect(queue.next() == nil)
    #expect(queue.knowsKeeping(nil) == nil)
    queue.knowsKeeping(false)?()
    #expect(woken.all == [true])
    #expect(queue.next()?.drop.kept == true)
    _ = queue.stopServing()
    _ = queue.serve(wake: {})
    #expect(queue.keeps == nil)
    #expect(queue.next() == nil)
    _ = queue.knowsKeeping(true)
    #expect(queue.next()?.drop.kept == true)
  }
}
