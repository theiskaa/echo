import EchoWire
import Testing

@testable import EchoFront

struct NewestPaceTests {
  @Test("however many paces come before one is heard, one waits, the newest, and the main actor is told once")
  func newestWaits() throws {
    let paces = NewestPace()
    let quick = try #require(KeyRepeatPace(delayMicroseconds: 225_000, intervalMicroseconds: 30_000))
    let told = [quick, .off, .standard, quick].map { paces.put($0) }
    #expect(told == [true, false, false, false])
    #expect(paces.take() == quick)
    #expect(paces.take() == nil)
    #expect(paces.put(.off))
  }
}
