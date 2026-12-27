import EchoLink
import EchoTestSupport
import Testing

@testable import EchoHost

struct CopiesSeenTests {
  private let viewer = KeyHash.sample("viewer")
  private let other = KeyHash.sample("other")

  @Test("only the same viewer goes on from where its last session stopped, once")
  func sameViewerOnce() {
    var seen = CopiesSeen()
    #expect(seen.begin(1, for: viewer, at: .zero) == nil)
    seen.end(1, for: viewer, through: 7, at: .zero)
    #expect(seen.begin(2, for: other, at: .zero) == nil)
    #expect(seen.begin(3, for: viewer, at: .zero) == nil)
  }

  @Test("a session that ended before it began to read leaves what the one before it saw to the next")
  func neverBegan() {
    var seen = CopiesSeen()
    _ = seen.begin(1, for: viewer, at: .zero)
    seen.end(1, for: viewer, through: 7, at: .zero)
    seen.end(2, for: viewer, through: 9, at: .zero)
    #expect(seen.begin(3, for: viewer, at: .zero) == 7)
  }
}
