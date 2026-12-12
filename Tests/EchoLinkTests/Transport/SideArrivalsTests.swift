import Synchronization
import Testing

@testable import EchoLink

struct SideArrivalsTests {
  @Test("a Mac that was never let in is granted no stream more, however many of its streams end")
  func neverLetIn() {
    let grants = Atomic(0)
    let arrivals = SideArrivals { grants.add(1, ordering: .relaxed) }
    for _ in 0..<LinkParameters.streams * 2 {
      arrivals.ended()
    }
    #expect(grants.load(ordering: .relaxed) == 0)
  }

  @Test("what ended before the session took the streams is granted as it takes them, and each one after as it ends")
  func owed() {
    let grants = Atomic(0)
    let arrivals = SideArrivals { grants.add(1, ordering: .relaxed) }
    arrivals.ended()
    arrivals.ended()
    let streams = arrivals.take()
    #expect(grants.load(ordering: .relaxed) == 2)
    arrivals.ended()
    #expect(grants.load(ordering: .relaxed) == 3)
    arrivals.close()
    arrivals.ended()
    #expect(grants.load(ordering: .relaxed) == 4)
    withExtendedLifetime(streams) {}
  }
}
