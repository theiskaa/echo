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

extension TransferQueueTests {
  @Test("files sent to be saved and never placed go before the display is known, once the session knows it keeps them")
  func savedNeverWaitsForPlaces() {
    var queue = TransferQueue(awaitsDisplay: true)
    _ = queue.serve(wake: {})
    var saved = FileDrop(files: [URL(filePath: "/d/a.txt")], x: 0, y: 0)
    saved.placesNever = true
    _ = queue.add(saved)
    #expect(queue.next() == nil)
    _ = queue.knowsKeeping(true)
    #expect(queue.next()?.drop.placesNever == true)
  }
}

extension TransferQueueTests {
  @Test("files to be saved sent again on a new session wait for it to say whether it keeps them, but not for a display")
  func savedSentAgainWaitsForTheAnswer() {
    var queue = TransferQueue(awaitsDisplay: true)
    var saved = FileDrop(files: [URL(filePath: "/d/a.txt")], x: 0, y: 0)
    saved.placesNever = true
    let job = TransferJob(drop: saved)
    #expect(!queue.mayOfferAfresh(job))
    _ = queue.knowsKeeping(true)
    #expect(queue.mayOfferAfresh(job))
    #expect(!queue.mayOfferAfresh(TransferJob(drop: FileDrop(files: saved.files, x: 0, y: 0))))
  }
}
