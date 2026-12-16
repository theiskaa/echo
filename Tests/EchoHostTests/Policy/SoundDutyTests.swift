import EchoWire
import Testing

@testable import EchoHost

/// Which pending sound operation the owner runs next, for each mix of what came at once.
struct SoundDutyTests {
  private typealias Served = SoundDuty.Served

  private static func wanted(_ request: UInt32, _ profile: SoundProfile? = .local) throws -> SoundWanted {
    try #require(SoundWanted(request: request, profile: profile))
  }

  // The news a guard holds after `told`, the person here having let the viewer hear and the screen unlocked first
  // unless `told` says otherwise.
  private static func news(open: Bool = true, _ told: (SoundGuard) throws -> Void) rethrows -> SoundGuard.News {
    let guarded = SoundGuard()
    if open {
      guarded.leave(true)
      guarded.lock(false)
    }
    try told(guarded)
    return guarded.news
  }

  private static func next(
    _ news: SoundGuard.News,
    served: Served? = nil,
    asking: UInt32? = nil,
    taken: UInt32 = 0
  ) -> SoundDuty {
    SoundDuty.next(news, served: served, asking: asking, taken: taken)
  }

  @Test("a session ending ends the owner, whatever else waits")
  func ending() throws {
    let news = try Self.news {
      $0.asked(try Self.wanted(1))
      $0.end()
    }
    #expect(Self.next(news, served: Served(request: 1, epoch: 1, started: true), asking: 1) == .end)
  }

  @Test("a setup still admitted owes nothing until its ready, which starts it once, and only its own")
  func ready() throws {
    let served = Served(request: 1, epoch: 4, started: false)
    let waiting = try Self.news { $0.asked(try Self.wanted(1)) }
    #expect(Self.next(waiting, served: served, taken: 1) == .wait)
    let readied = try Self.news {
      $0.asked(try Self.wanted(1))
      $0.readied(try #require(SoundReady(request: 1, epoch: 4)))
    }
    #expect(Self.next(readied, served: served, taken: 1) == .begin)
    #expect(Self.next(readied, served: Served(request: 1, epoch: 5, started: false), taken: 1) == .wait)
    #expect(Self.next(readied, served: Served(request: 1, epoch: 4, started: true), taken: 1) == .wait)
  }

  @Test("a mute while sound goes stops what is served unanswered, then the mute is taken up, lock read or not")
  func muteWhileServed() throws {
    let served = Served(request: 1, epoch: 4, started: true)
    let muted = try Self.news {
      $0.asked(try Self.wanted(1))
      $0.asked(try Self.wanted(2, nil))
    }
    #expect(Self.next(muted, served: served, taken: 1) == .stop(answer: nil))
    #expect(Self.next(muted, taken: 1) == .take(try Self.wanted(2, nil)))
    let unread = try Self.news(open: false) { $0.asked(try Self.wanted(2, nil)) }
    #expect(Self.next(unread, taken: 1) == .take(try Self.wanted(2, nil)))
  }

  @Test("a newer ask replacing what is served stops it first, then is taken up, once the lock is read")
  func replaced() throws {
    let served = Served(request: 1, epoch: 4, started: true)
    let replaced = try Self.news {
      $0.asked(try Self.wanted(1))
      $0.asked(try Self.wanted(2))
    }
    #expect(Self.next(replaced, served: served, taken: 1) == .stop(answer: nil))
    #expect(Self.next(replaced, taken: 1) == .take(try Self.wanted(2)))
    #expect(Self.next(replaced, taken: 2) == .wait)
    let unread = try Self.news(open: false) { $0.asked(try Self.wanted(2)) }
    #expect(Self.next(unread, taken: 1) == .wait)
  }

  @Test("a setup whose capture or sending failed stops and says why, and a lock stops it as stopped")
  func failedOrLocked() throws {
    let served = Served(request: 1, epoch: 4, started: true)
    let failed = try Self.news {
      $0.asked(try Self.wanted(1))
      $0.fail(4, .unavailable)
    }
    #expect(Self.next(failed, served: served, taken: 1) == .stop(answer: .unavailable))
    #expect(Self.next(failed, served: Served(request: 1, epoch: 5, started: true), taken: 1) == .wait)
    let locked = try Self.news {
      $0.asked(try Self.wanted(1))
      $0.lock(true)
    }
    #expect(Self.next(locked, served: served, taken: 1) == .stop(answer: .stopped))
  }

  @Test("an ask waiting for the person here goes on at a yes, is denied at a no, and stops at a lock")
  func promptAnswered() throws {
    let wanted = try Self.wanted(1)
    let asked = Self.news(open: false) {
      $0.lock(false)
      $0.asked(wanted)
    }
    #expect(Self.next(asked, asking: 1, taken: 1) == .wait)
    let yes = Self.news(open: false) {
      $0.lock(false)
      $0.asked(wanted)
      $0.leave(true)
    }
    #expect(Self.next(yes, asking: 1, taken: 1) == .unask(askedNoMore: false, then: .consider(wanted)))
    let no = Self.news(open: false) {
      $0.lock(false)
      $0.asked(wanted)
      $0.leave(false)
    }
    #expect(Self.next(no, asking: 1, taken: 1) == .unask(askedNoMore: false, then: .abandon(1, .denied)))
    let locked = Self.news(open: false) {
      $0.lock(false)
      $0.asked(wanted)
      $0.lock(true)
    }
    #expect(Self.next(locked, asking: 1, taken: 1) == .unask(askedNoMore: true, then: .abandon(1, .stopped)))
  }

  @Test("an ask waiting for the person here that a newer one replaced waits no more, and the newer is taken up next")
  func promptReplaced() throws {
    let replaced = try Self.news(open: false) {
      $0.lock(false)
      $0.asked(try Self.wanted(1))
      $0.asked(try Self.wanted(2, nil))
    }
    #expect(Self.next(replaced, asking: 1, taken: 1) == .unask(askedNoMore: true, then: nil))
    #expect(Self.next(replaced, taken: 1) == .take(try Self.wanted(2, nil)))
  }

  @Test("what is served stops before an ask waiting for the person here is settled, and both before a new ask")
  func order() throws {
    let news = try Self.news {
      $0.asked(try Self.wanted(1))
      $0.asked(try Self.wanted(2))
      $0.end()
    }
    #expect(Self.next(news, served: Served(request: 1, epoch: 4, started: true), asking: 1) == .end)
    let all = try Self.news {
      $0.asked(try Self.wanted(1))
      $0.asked(try Self.wanted(2))
      $0.asked(try Self.wanted(3))
    }
    let served = Served(request: 1, epoch: 4, started: true)
    #expect(Self.next(all, served: served, asking: 2, taken: 2) == .stop(answer: nil))
    #expect(Self.next(all, asking: 2, taken: 2) == .unask(askedNoMore: false, then: nil))
    #expect(Self.next(all, taken: 2) == .take(try Self.wanted(3)))
  }

  @Test("an ask over for good that one in another profile replaced is told it stopped, and the newer one passed over")
  func overThenAskedAgain() throws {
    let served = Served(request: 1, epoch: 4, started: true)
    let stoppedFirst = try Self.news {
      $0.asked(try Self.wanted(1))
      $0.expire()
      $0.asked(try Self.wanted(2, .cellular))
    }
    #expect(Self.next(stoppedFirst, served: served, taken: 1) == .stopOver(passing: 2))
    let askedFirst = try Self.news {
      $0.asked(try Self.wanted(1))
      $0.asked(try Self.wanted(2, .cellular))
      $0.expire()
    }
    #expect(Self.next(askedFirst, served: served, taken: 1) == .stopOver(passing: 2))
    // Only replaced, the newer ask is answered itself; muted, the mute is.
    let replaced = try Self.news {
      $0.asked(try Self.wanted(1))
      $0.asked(try Self.wanted(2, .cellular))
    }
    #expect(Self.next(replaced, served: served, taken: 1) == .stop(answer: nil))
    let muted = try Self.news {
      $0.asked(try Self.wanted(1))
      $0.expire()
      $0.asked(try Self.wanted(2, nil))
    }
    #expect(Self.next(muted, served: served, taken: 1) == .stop(answer: nil))
    // Muted and pressed again, the press is the viewer's own: what is served stops, and the press is taken up.
    let pressedAgain = try Self.news {
      $0.asked(try Self.wanted(1))
      $0.expire()
      $0.asked(try Self.wanted(2, nil))
      $0.asked(try Self.wanted(3))
    }
    #expect(Self.next(pressedAgain, served: served, taken: 1) == .stop(answer: nil))
    #expect(Self.next(pressedAgain, served: nil, taken: 1) == .take(try Self.wanted(3)))
  }

  @Test("an ask over for good before it was taken up passes over a newer one that only carries its press on")
  func overBeforeTaken() throws {
    let stopped = try Self.news {
      $0.asked(try Self.wanted(1))
      $0.asked(try Self.wanted(2, .cellular))
      $0.expire()
      $0.asked(try Self.wanted(3, .poorPath))
    }
    #expect(Self.next(stopped, served: nil, taken: 1) == .stopOver(passing: 3))
    // Stopped as it came, the ask itself is told it stopped, which ends the press before any ask after it comes;
    // muted and pressed again, the press is the viewer's own.
    let endedAsItCame = try Self.news {
      $0.asked(try Self.wanted(1))
      $0.asked(try Self.wanted(2, .cellular))
      $0.expire()
    }
    #expect(Self.next(endedAsItCame, served: nil, taken: 1) == .stopOver(passing: 2))
    // Muted and pressed again, the press is the viewer's own: its mute ended the press stopped, told or not.
    let pressedAgain = try Self.news {
      $0.asked(try Self.wanted(1))
      $0.asked(try Self.wanted(2, .cellular))
      $0.expire()
      $0.asked(try Self.wanted(3, nil))
      $0.asked(try Self.wanted(4))
    }
    #expect(Self.next(pressedAgain, served: nil, taken: 1) == .take(try Self.wanted(4)))
    let toldThenPressed = try Self.news {
      $0.asked(try Self.wanted(1))
      $0.asked(try Self.wanted(2, .cellular))
      $0.expire()
      $0.answered(try #require(SoundState(request: 2, answer: .stopped)))
      $0.asked(try Self.wanted(3, nil))
      $0.asked(try Self.wanted(4))
    }
    #expect(!toldThenPressed.owesStop)
    #expect(Self.next(toldThenPressed, served: nil, taken: 2) == .take(try Self.wanted(4)))
  }

  @Test("a stop the viewer wasn't told of stays owed whatever is taken up meanwhile, and is told before anything after")
  func stopOwed() throws {
    // Stopped while the owner took the ask up and waited on its setup: still owed though it was taken.
    let stoppedWhileTaken = try Self.news {
      $0.asked(try Self.wanted(1))
      $0.asked(try Self.wanted(2, .cellular))
      $0.expire()
      $0.asked(try Self.wanted(3, .poorPath))
    }
    #expect(stoppedWhileTaken.owesStop)
    #expect(Self.next(stoppedWhileTaken, served: nil, taken: 2) == .stopOver(passing: 3))
    // Told once, nothing more is owed.
    let told = try Self.news {
      $0.asked(try Self.wanted(1))
      $0.asked(try Self.wanted(2, .cellular))
      $0.expire()
      $0.answered(try #require(SoundState(request: 2, answer: .stopped)))
    }
    #expect(!told.owesStop)
    #expect(Self.next(told, served: nil, taken: 2) == .wait)
  }

  @Test("a press after the Mac ended the one before, its end said back, is taken up though Stop Sound came late")
  func retryAfterEnd() throws {
    let retried = try Self.news {
      $0.asked(try Self.wanted(1))
      $0.answered(try #require(SoundState(request: 1, answer: .unavailable)))
      $0.expire()
      $0.asked(try Self.wanted(2, nil))
      $0.asked(try Self.wanted(3))
    }
    #expect(!retried.owesStop)
    #expect(Self.next(retried, served: nil, taken: 1) == .take(try Self.wanted(3)))
  }
}
