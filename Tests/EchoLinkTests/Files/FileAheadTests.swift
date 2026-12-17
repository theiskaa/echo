import Foundation
import Synchronization
import Testing

@testable import EchoLink

struct FileAheadTests {
  // A step of exactly a block's worth, so one alone fills the way.
  private static let whole = FileStep.plain([.bytes(Data(count: FileAhead.most))], size: FileAhead.most)

  private static func small(_ byte: UInt8) -> FileStep {
    .plain([.bytes(Data([byte]))], size: 1)
  }

  @Test("steps come out in the order they went in")
  func order() async {
    let ahead = FileAhead()
    var maker = ahead.maker()
    for byte in UInt8(1)...3 {
      #expect(await maker.hand(Self.small(byte)))
    }
    maker.finish()
    var taker = ahead.taker()
    var steps: [FileStep] = []
    while let step = await taker.next() {
      steps.append(step)
    }
    #expect(steps == [Self.small(1), Self.small(2), Self.small(3)])
  }

  @Test("the maker waits while a block's worth waits, and goes on as the sender takes them")
  func bound() async {
    let ahead = FileAhead()
    let events = Mutex<[String]>([])
    async let made: Void = {
      var maker = ahead.maker()
      for count in 1...3 {
        events.withLock { $0.append("hand \(count)") }
        _ = await maker.hand(Self.whole)
      }
      maker.finish()
    }()
    var taker = ahead.taker()
    var taken = 0
    while true {
      events.withLock { $0.append("take \(taken + 1)") }
      guard await taker.next() != nil else {
        break
      }
      taken += 1
    }
    await made
    #expect(taken == 3)
    let log = events.withLock { $0 }
    // A step of a block's worth holds the maker until the sender takes it.
    for count in 2...3 {
      let took = log.firstIndex(of: "take \(count - 1)") ?? log.endIndex
      let handed = log.firstIndex(of: "hand \(count)") ?? -1
      #expect(took < handed)
    }
  }

  // On the main actor, as the maker hands on and waits on the actor it is called from: told it began, the test goes on
  // only once the maker gave the actor up, which it does first at its wait, with its step handed on.
  @MainActor
  @Test("a sender that ends closes the way ahead, and the maker waiting for room stops", .timeLimit(.minutes(1)))
  func closed() async {
    let ahead = FileAhead()
    let (handing, began) = AsyncStream<Void>.makeStream()
    async let handed: Bool = { @MainActor in
      var maker = ahead.maker()
      began.yield()
      return await maker.hand(Self.whole)
    }()
    var signals = handing.makeAsyncIterator()
    await signals.next()
    ahead.close()
    #expect(await handed == false)
    // The step that reaches the sender was handed on before the close, so the maker's false came from its wait.
    var taker = ahead.taker()
    #expect(await taker.next() == Self.whole)
  }
}
