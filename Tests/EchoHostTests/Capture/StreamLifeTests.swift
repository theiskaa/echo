import Testing

@testable import EchoHost

struct StreamLifeTests {
  // A life whose stream started and runs, with the number it was given.
  private static func running(_ stream: String = "first") -> (life: StreamLife<String>, id: UInt64) {
    var life = StreamLife<String>()
    _ = life.startBegan()
    let id = life.opened(stream)
    _ = life.startReturned(id, succeeded: true)
    life.runs()
    _ = life.startEnded(missedGone: false)
    return (life, id)
  }

  @Test(
    "nothing is said left out while no stream runs and none starts, and a stream being made counts as running with nothing left out, whatever the one before left out"
  )
  func told() {
    var life = StreamLife<String>()
    #expect(life.told == nil)
    _ = life.startBegan()
    #expect(life.told == [])
    let id = life.opened("first")
    _ = life.startReturned(id, succeeded: true)
    life.tookFilter([7], on: id)
    _ = life.startEnded(missedGone: false)
    #expect(life.told == [7])
    let replaced = life.startBegan()
    #expect(replaced?.stream == "first")
    #expect(replaced?.id == id)
    #expect(life.told == [])
    _ = life.startEnded(missedGone: false)
    #expect(life.told == nil)
  }

  @Test("a stream whose start failed doesn't run: it is let go, and the picture halts")
  func startFailed() {
    var life = StreamLife<String>()
    _ = life.startBegan()
    let id = life.opened("first")
    let halts = life.halts
    let returned = life.startReturned(id, succeeded: false)
    #expect(!returned.runs)
    #expect(returned.stopping?.stream == "first")
    #expect(life.held == nil)
    #expect(life.halts == halts &+ 1)
    #expect(!life.isChanging)
  }

  @Test("a stream that started under a picture finished meanwhile doesn't run, and counts as running no longer")
  func finishedWhileStarting() {
    var life = StreamLife<String>()
    _ = life.startBegan()
    let id = life.opened("first")
    let stopped = life.finish()
    let returned = life.startReturned(id, succeeded: true)
    #expect(stopped?.stream == "first")
    #expect(stopped?.id == id)
    #expect(!returned.runs)
    #expect(returned.stopping == nil)
    #expect(life.isFinished)
    _ = life.startEnded(missedGone: false)
    #expect(life.told == nil)
  }

  @Test(
    "a start that a newer one replaced returns without running, halting nothing more, and the newer stream still counts as starting, so a filter change waits for it to settle"
  )
  func replacedWhileStarting() {
    var life = StreamLife<String>()
    _ = life.startBegan()
    let first = life.opened("first")
    let replaced = life.startBegan()
    let second = life.opened("second")
    let halts = life.halts
    let firstReturned = life.startReturned(first, succeeded: true)
    _ = life.startEnded(missedGone: false)
    let changed = life.windowsChanged(missedGone: true)
    #expect(replaced?.stream == "first")
    #expect(replaced?.id == first)
    #expect(!firstReturned.runs)
    #expect(firstReturned.stopping == nil)
    #expect(life.holds(second))
    #expect(life.halts == halts)
    #expect(life.isChanging)
    #expect(!changed.updates)
    #expect(life.startReturned(second, succeeded: true).runs)
    #expect(!life.isChanging)
  }

  @Test("a replaced start still under way doesn't hold back a filter change on the newer stream, which runs")
  func replacedStillStarting() {
    var life = StreamLife<String>()
    _ = life.startBegan()
    let first = life.opened("first")
    _ = life.startBegan()
    let second = life.opened("second")
    _ = life.startReturned(second, succeeded: true)
    life.runs()
    _ = life.startEnded(missedGone: false)
    let changed = life.windowsChanged(missedGone: true)
    #expect(!life.isChanging)
    #expect(changed.updates)
    let firstReturned = life.startReturned(first, succeeded: true)
    #expect(!firstReturned.runs)
    #expect(firstReturned.stopping == nil)
    #expect(life.holds(second))
  }

  @Test("a filter is said only for the stream held: one replaced meanwhile says nothing for its successor")
  func filterOfTheStreamHeld() {
    var (life, first) = Self.running()
    life.tookFilter([7], on: first)
    _ = life.startBegan()
    let second = life.opened("second")
    life.tookFilter([9], on: first)
    #expect(life.leftOut == [])
    life.tookFilter([9], on: second)
    #expect(life.leftOut == [9])
  }

  @Test("a change of size counts as a change begun, and neither halts the picture nor lets its stream go")
  func resizeKeeps() {
    var (life, id) = Self.running()
    life.tookFilter([7], on: id)
    let halts = life.halts
    let begun = life.begun
    #expect(life.resizeBegan(id) == begun + 1)
    #expect(life.isChanging)
    let resized = life.resizeReturned(id, succeeded: false)
    #expect(!resized)
    #expect(!life.isChanging)
    #expect(life.holds(id))
    #expect(life.halts == halts)
    #expect(life.told == [7])
  }

  @Test("every way the picture stops is a halt that lets its stream go, so nothing that stream still delivers counts")
  func stopsHalt() {
    let halts = Self.running().life.halts
    let ways: [(inout StreamLife<String>) -> StreamLife<String>.Held?] = [
      { $0.stop() }, { $0.finish() }, { $0.startBegan() }, { $0.gaveUp(missedWindow: true) },
    ]
    for stop in ways {
      var (life, id) = Self.running()
      let stopped = stop(&life)
      #expect(stopped?.stream == "first")
      #expect(stopped?.id == id)
      #expect(life.held == nil)
      #expect(life.halts == halts &+ 1)
    }
  }

  @Test("a change while an update runs is owed, and the update running takes it before it ends, so only one runs")
  func oneUpdate() {
    var (life, _) = Self.running()
    let first = life.windowsChanged(missedGone: true)
    let second = life.windowsChanged(missedGone: true)
    #expect(first.updates)
    #expect(!second.updates)
    let owed = life.takeOwed()
    let owedAgain = life.takeOwed()
    #expect(owed)
    #expect(!owedAgain)
    _ = life.updateEnded(applied: true, for: life.held?.id, missedGone: true)
    let later = life.windowsChanged(missedGone: true)
    #expect(later.updates)
  }

  @Test("a change while a stream starts or changes size starts no update: it is owed, for the stream to settle")
  func owedWhileChanging() {
    var life = StreamLife<String>()
    _ = life.startBegan()
    _ = life.opened("first")
    let changed = life.windowsChanged(missedGone: true)
    #expect(!changed.updates)
    #expect(life.owesUpdate)
  }

  @Test("an update that wasn't applied stays owed while there is a stream, and not once there is none")
  func owedAfterFailure() {
    var (life, _) = Self.running()
    _ = life.windowsChanged(missedGone: true)
    _ = life.takeOwed()
    _ = life.updateEnded(applied: false, for: life.held?.id, missedGone: true)
    #expect(life.owesUpdate)
    _ = life.windowsChanged(missedGone: true)
    _ = life.takeOwed()
    _ = life.stop()
    _ = life.updateEnded(applied: false, for: life.held?.id, missedGone: true)
    #expect(!life.owesUpdate)
  }

  @Test(
    "a picture that stopped over a window it couldn't find may run again once no window is required, once, and one that stopped because its stream took no filter doesn't"
  )
  func runsAgain() {
    var (missed, _) = Self.running()
    _ = missed.gaveUp(missedWindow: true)
    let stillRequired = missed.windowsChanged(missedGone: false)
    let letBack = missed.windowsChanged(missedGone: true)
    let again = missed.windowsChanged(missedGone: true)
    #expect(!stillRequired.restarts)
    #expect(letBack.restarts)
    #expect(!again.restarts)
    var (refused, _) = Self.running()
    _ = refused.gaveUp(missedWindow: false)
    let changed = refused.windowsChanged(missedGone: true)
    #expect(!changed.restarts)
  }

  @Test("a start refused over a window that wasn't listed may be tried again once none is required, but not mid-start")
  func refusedStartRunsAgain() {
    var life = StreamLife<String>()
    _ = life.startBegan()
    life.missedWindow()
    let midStart = life.windowsChanged(missedGone: true)
    _ = life.startEnded(missedGone: false)
    let after = life.windowsChanged(missedGone: true)
    #expect(!midStart.restarts)
    #expect(after.restarts)
  }

  @Test("a window let back while a refused start was still under way lets the picture run again as that start ends")
  func letBackMidStart() {
    var life = StreamLife<String>()
    _ = life.startBegan()
    life.missedWindow()
    let midStart = life.windowsChanged(missedGone: true)
    let ended = life.startEnded(missedGone: true)
    let again = life.windowsChanged(missedGone: true)
    #expect(!midStart.restarts)
    #expect(ended)
    #expect(!again.restarts)
  }

  @Test("a stream that runs clears what stopped the picture before, so a later change starts nothing again")
  func runningClears() {
    var life = StreamLife<String>()
    _ = life.startBegan()
    life.missedWindow()
    _ = life.startEnded(missedGone: false)
    _ = life.startBegan()
    let id = life.opened("first")
    _ = life.startReturned(id, succeeded: true)
    life.runs()
    _ = life.startEnded(missedGone: false)
    _ = life.stop()
    let changed = life.windowsChanged(missedGone: true)
    #expect(!changed.restarts)
  }

  @Test("an update that gave up over a window which went as it gave up lets the picture run again, once")
  func gaveUpLetBack() {
    var (life, _) = Self.running()
    _ = life.windowsChanged(missedGone: false)
    _ = life.takeOwed()
    // The window goes while the update still runs: owed, and nothing restarts while the stream is held.
    let letBack = life.windowsChanged(missedGone: true)
    _ = life.gaveUp(missedWindow: true)
    let ended = life.updateEnded(applied: false, for: life.held?.id, missedGone: true)
    #expect(!life.owesUpdate)
    let again = life.windowsChanged(missedGone: true)
    #expect(!letBack.restarts)
    #expect(ended)
    #expect(!again.restarts)
  }

  @Test("a start that fails for another reason after one refused over a window never runs the picture again")
  func refusedThenFailed() {
    var life = StreamLife<String>()
    _ = life.startBegan()
    life.missedWindow()
    _ = life.startEnded(missedGone: false)
    _ = life.startBegan()
    let id = life.opened("first")
    _ = life.startReturned(id, succeeded: false)
    let ended = life.startEnded(missedGone: true)
    let changed = life.windowsChanged(missedGone: true)
    #expect(!ended)
    #expect(!changed.restarts)
  }
}
