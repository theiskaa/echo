import Testing

@testable import EchoMobile

struct DeleteRunTests {
  @Test("a run of on-screen Deletes is one held Delete, its later presses repeats")
  func oneHeldDelete() {
    var run = DeleteRun()
    #expect(run.call(at: .zero) == [.down])
    #expect(run.call(at: .milliseconds(500)) == [.again])
    #expect(run.call(at: .milliseconds(600)) == [.again])
    #expect(run.end() == [.up])
    #expect(run.end().isEmpty)
  }

  @Test("a run sends exactly one Delete per call, never more, however the calls come")
  func oneDeletePerCall() {
    var run = DeleteRun()
    var deletes = 0
    var ups = 0
    let gaps: [Duration] = [.zero, .milliseconds(90), .milliseconds(5), .seconds(2), .milliseconds(150), .seconds(1)]
    var now = Duration.zero
    for gap in gaps {
      now += gap
      for step in run.tick(at: now) + run.call(at: now) {
        switch step {
        case .down, .again: deletes += 1
        case .up: ups += 1
        }
      }
    }
    #expect(deletes == gaps.count)
    #expect(ups == 2)
  }

  @Test("a Delete run ends after the wait with no call, the first call's wait spanning the keyboard's pause")
  func endsAfterTheWait() {
    var run = DeleteRun()
    _ = run.call(at: .zero)
    #expect(run.tick(at: DeleteRun.firstWait - .milliseconds(1)).isEmpty)
    #expect(run.call(at: DeleteRun.firstWait - .milliseconds(1)) == [.again])
    let last = DeleteRun.firstWait - .milliseconds(1)
    #expect(run.tick(at: last + DeleteRun.wait - .milliseconds(1)).isEmpty)
    #expect(run.tick(at: last + DeleteRun.wait) == [.up])
    #expect(!run.isRunning)
  }

  @Test("a call after the wait passed ends the run before it and begins another")
  func lateCallBeginsAnother() {
    var run = DeleteRun()
    _ = run.call(at: .zero)
    #expect(run.call(at: DeleteRun.firstWait) == [.up, .down])
    #expect(run.calls == 1)
    #if DEBUG
      #expect(run.runs == 2)
    #endif
  }
}
