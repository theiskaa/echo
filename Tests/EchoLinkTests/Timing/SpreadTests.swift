import EchoLink
import Testing

struct SpreadTests {
  private static let millisecond: UInt64 = 1_000_000

  @Test("a time goes in the bucket a quarter of a doubling wide whose upper edge is the first above it")
  func buckets() {
    #expect(Spread.bucket(ofTime: 0) == 0)
    #expect(Spread.bucket(ofTime: Self.millisecond - 1) == 0)
    #expect(Spread.bucket(ofTime: Self.millisecond) == 1)
    #expect(Spread.bucket(ofTime: 2 * Self.millisecond) == 5)
    #expect(Spread.bucket(ofTime: 16 * Self.millisecond) == 17)
    #expect(Spread.bucket(ofTime: 17 * Self.millisecond) == 17)
    #expect(Spread.bucket(ofTime: 1_000_000 * Self.millisecond) == 63)
  }

  @Test("its line says how many, the largest in whole milliseconds, and the buckets that counted anything")
  func line() {
    var spread = Spread(.time)
    #expect(spread.line == "0")
    spread.add(500_000)
    spread.add(16 * Self.millisecond)
    spread.add(17 * Self.millisecond)
    #expect(spread.line == "3/17/0:1,17:2")
  }

  @Test("whole numbers each have a bucket of their own, the largest beyond the last sharing it")
  func whole() {
    var spread = Spread(.whole)
    spread.add(22)
    spread.add(22)
    spread.add(18)
    spread.add(500)
    #expect(spread.line == "4/500/18:1,22:2,63:1")
  }

  @Test("cleared, it counts afresh")
  func cleared() {
    var spread = Spread(.whole)
    spread.add(3)
    spread.clear()
    spread.add(4)
    #expect(spread.line == "1/4/4:1")
  }
}
