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
    guarded.leave(true)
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
    guarded.leave(true)
    guarded.lock(false)
    guarded.asked(try Self.wanted(1))
    guarded.asked(try Self.wanted(2))
    #expect(guarded.lapse(1, after: 1, unlocked: true))
    #expect(guarded.news.admits(2))
    #expect(!guarded.lapse(2, after: 2, unlocked: true))
    #expect(guarded.lapse(2, after: 2, unlocked: true))
    #expect(!guarded.news.admits(2))
  }

  @Test("sound goes on while two of every three replies to this Mac's probes, a quarter second apart, are lost")
  func repliesLost() throws {
    let guarded = SoundGuard()
    guarded.leave(true)
    guarded.lock(false)
    guarded.asked(try Self.wanted(1))
    let heardEvery = ProbeBeat.pictureInterval * 3
    var (heard, checked) = (heardEvery, SoundLimits.leaseCheck)
    while checked < .seconds(60) {
      if heard <= checked {
        guarded.heard()
        heard += heardEvery
      } else {
        #expect(!guarded.lapse(1, after: SoundLimits.leaseChecks, unlocked: true))
        checked += SoundLimits.leaseCheck
      }
    }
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

  @Test("an ask before the person answers stands but isn't heard until a yes; one made after a no never is")
  func personAnswers() throws {
    let guarded = SoundGuard()
    guarded.lock(false)
    guarded.asked(try Self.wanted(1))
    #expect(guarded.news.stands(1))
    #expect(!guarded.news.admits(1))
    #expect(guarded.answers(try #require(SoundState(request: 1, answer: .asking))))
    guarded.leave(true)
    #expect(guarded.news.admits(1))
    #expect(!guarded.answers(try #require(SoundState(request: 1, answer: .asking))))
    guarded.leave(false)
    #expect(!guarded.news.stands(1))
    guarded.asked(try Self.wanted(2))
    guarded.leave(true)
    #expect(!guarded.news.admits(2))
    guarded.asked(try Self.wanted(3))
    #expect(guarded.news.admits(3))
  }

  @Test("passing over asks up to one leaves a newer ask standing, as a press made since the owner chose to")
  func expiredThrough() throws {
    let guarded = SoundGuard()
    guarded.leave(true)
    guarded.lock(false)
    guarded.asked(try Self.wanted(2))
    guarded.asked(try #require(SoundWanted(request: 3, profile: nil)))
    guarded.asked(try Self.wanted(4))
    guarded.expire(through: 2)
    #expect(guarded.news.isOver(2) && !guarded.news.isOver(4))
    #expect(guarded.news.admits(4))
  }
}
