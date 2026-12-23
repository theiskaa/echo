import Synchronization
import Testing

@testable import EchoLink

struct SideHoldTests {
  private final class Stream: Sendable {}

  @Test("a side stream the viewer opened is kept from the moment it arrives, and its end grants one stream more, once")
  func accepted() async {
    let grants = Atomic(0)
    let keeping = KeptParts(most: .max, forGood: true)
    weak var kept: Stream?
    do {
      let stream = Stream()
      kept = stream
      let hold = SideHold.accepted(stream, keptBy: keeping) { grants.add(1, ordering: .relaxed) }
      // Kept before anything runs on it, so a read cut short or a hold dropped can never let it go.
      #expect(keeping.count == 1)
      #expect(grants.load(ordering: .relaxed) == 0)
      hold.release()
      hold.release()
    }
    #expect(kept != nil)
    #expect(grants.load(ordering: .relaxed) == 1)
  }

  @Test("a side stream this Mac opened is kept from the moment it opens, weighing nothing")
  func opened() {
    let keeping = KeptParts(most: .max, forGood: true)
    weak var kept: Stream?
    do {
      let stream = Stream()
      kept = stream
      let hold = SideHold.opened(stream, keptBy: keeping)
      #expect(keeping.count == 1)
      hold.release()
    }
    #expect(kept != nil)
    #expect(keeping.bytes == 0)
  }

  @Test("where nothing is kept, a side stream is let go as it is settled, however it ended and on either Mac")
  func lettingGo() {
    let letGo = KeptParts(most: .max, forGood: false)
    let grants = Atomic(0)
    weak var accepted: Stream?
    weak var opened: Stream?
    do {
      let stream = Stream()
      accepted = stream
      SideHold.accepted(stream, keptBy: letGo) { grants.add(1, ordering: .relaxed) }
        .release()
    }
    do {
      let stream = Stream()
      opened = stream
      SideHold.opened(stream, keptBy: letGo)
        .release()
    }
    #expect(accepted == nil)
    #expect(opened == nil)
    #expect(grants.load(ordering: .relaxed) == 1)
    #expect(letGo.count == 0)
  }

  @Test("a side stream whose last copy goes without being ended is settled the same way, and its waiter hears it")
  func lastCopy() async {
    weak var gone: Stream?
    let settled = Atomic(0)
    let released: Ending
    do {
      let stream = Stream()
      gone = stream
      let hold = SideHold(stream) { _ in settled.add(1, ordering: .relaxed) }
      released = hold.released
    }
    await released.wait()
    #expect(settled.load(ordering: .relaxed) == 1)
    #expect(gone == nil)
  }

  @Test("a release while a send still runs waits for it to end before the stream is settled")
  func sendRunning() async {
    let settled = Atomic(0)
    let (lent, lend) = AsyncStream<Void>.makeStream()
    let (going, go) = AsyncStream<Void>.makeStream()
    let hold = SideHold(Stream()) { _ in settled.add(1, ordering: .relaxed) }
    let sending = Task {
      await hold.lending { _ in
        lend.yield()
        for await _ in going {
          return
        }
      }
    }
    for await _ in lent {
      break
    }
    hold.release()
    #expect(!hold.released.hasEnded)
    #expect(settled.load(ordering: .relaxed) == 0)
    go.yield()
    await sending.value
    #expect(hold.released.hasEnded)
    #expect(settled.load(ordering: .relaxed) == 1)
    let after = await hold.lending { _ in true }
    #expect(after == nil)
  }
}
