import EchoWire
import Testing

@testable import EchoHost

struct SoundGuardTests {
  private static func wanted(_ request: UInt32) throws -> SoundWanted {
    try #require(SoundWanted(request: request, profile: .local))
  }

  @Test("an ask made while the screen is locked is never heard, even once it unlocks")
  func askedWhileLocked() throws {
    let guarded = SoundGuard()
    guarded.lock(true)
    guarded.asked(try Self.wanted(1))
    guarded.lock(false)
    #expect(!guarded.news.admits(1))
    guarded.asked(try Self.wanted(2))
    #expect(guarded.news.admits(2))
  }

  @Test("a lease of an ask a newer one replaced ends by itself, never the newer ask")
  func staleLease() throws {
    let guarded = SoundGuard()
    guarded.lock(false)
    guarded.asked(try Self.wanted(1))
    guarded.asked(try Self.wanted(2))
    #expect(guarded.lapse(1, after: 1, unlocked: true))
    #expect(guarded.news.admits(2))
    #expect(!guarded.lapse(2, after: 2, unlocked: true))
    #expect(guarded.lapse(2, after: 2, unlocked: true))
    #expect(!guarded.news.admits(2))
  }

  @Test("a ready for any ask but the newest is never kept")
  func readyForTheNewest() throws {
    let guarded = SoundGuard()
    guarded.lock(false)
    guarded.asked(try Self.wanted(2))
    guarded.readied(try #require(SoundReady(request: 1, epoch: 1)))
    #expect(guarded.news.ready == nil)
    guarded.readied(try #require(SoundReady(request: 2, epoch: 1)))
    #expect(guarded.news.ready?.request == 2)
  }
}
