import EchoTestSupport
import EchoViewer
import Testing

@testable import EchoFront

@MainActor
struct VisitStateUnlockTests {
  @Test("a try at the lock screen is over once the Mac unlocks or stops letting this device unlock it")
  func tryEndsWithItsLock() {
    var lockScreen = Watching.sample()
    lockScreen.locked = true
    lockScreen.mayUnlock = true
    var unlocked = lockScreen
    unlocked.locked = false
    var closed = lockScreen
    closed.mayUnlock = false
    for after in [unlocked, closed] {
      var state = VisitState.open()
      _ = state.connected(lockScreen)
      state.unlockTry = .sending
      _ = state.connected(lockScreen)
      #expect(state.unlockTry == .sending)
      _ = state.connected(after)
      #expect(state.unlockTry == .ready)
    }
  }

  @Test("a picture that stopped is asked for again as the lid opens and as the Mac unlocks, and not otherwise")
  func pictureAskedAgain() {
    var closed = Watching.sample(.pictureFailed)
    closed.lidClosed = true
    closed.locked = true
    var opened = closed
    opened.lidClosed = false
    var unlocked = opened
    unlocked.locked = false
    var state = VisitState.open()
    #expect(state.heard(.connected(closed))?.askPictureAgain == false)
    #expect(state.heard(.connected(closed))?.askPictureAgain == false)
    #expect(state.heard(.connected(opened))?.askPictureAgain == true)
    #expect(state.heard(.connected(unlocked))?.askPictureAgain == true)
    #expect(state.heard(.connected(unlocked))?.askPictureAgain == false)
  }

  @Test("an unlock while the picture asked as the lid opened is on its way is owed until one draws, though it started")
  func pictureOwed() {
    var opened = Watching.sample(.pictureFailed)
    opened.locked = true
    var asked = opened
    asked.retry()
    var unlocked = asked
    unlocked.locked = false
    var started = unlocked
    started.retrying = false
    started.pictureProblem = nil
    var stoppedAgain = unlocked
    stoppedAgain.pictureProblem = .pictureFailed
    stoppedAgain.retrying = false
    var state = VisitState.open()
    _ = state.heard(.connected(opened))
    _ = state.heard(.connected(asked))
    #expect(state.heard(.connected(unlocked))?.askPictureAgain == false)
    #expect(state.heard(.connected(started))?.askPictureAgain == false)
    #expect(state.heard(.connected(stoppedAgain))?.askPictureAgain == true)
    #expect(state.heard(.connected(stoppedAgain))?.askPictureAgain == false)
    var drew = started
    drew.drawnGeneration = (started.drawnGeneration ?? 0) + 1
    var stoppedAfterDrawing = drew
    stoppedAfterDrawing.pictureProblem = .pictureFailed
    var again = VisitState.open()
    _ = again.heard(.connected(opened))
    _ = again.heard(.connected(asked))
    _ = again.heard(.connected(unlocked))
    _ = again.heard(.connected(drew))
    #expect(again.heard(.connected(stoppedAfterDrawing))?.askPictureAgain == false)
  }

  @Test("an unlock after the picture asked as the lid opened started, before it drew, is owed if that one stops")
  func pictureOwedAfterStart() {
    var opened = Watching.sample(.pictureFailed)
    opened.locked = true
    var asked = opened
    asked.retry()
    var started = asked
    started.retrying = false
    started.pictureProblem = nil
    var unlocked = started
    unlocked.locked = false
    var stopped = unlocked
    stopped.pictureProblem = .pictureFailed
    var state = VisitState.open()
    _ = state.heard(.connected(opened))
    _ = state.heard(.connected(asked))
    _ = state.heard(.connected(started))
    #expect(state.heard(.connected(unlocked))?.askPictureAgain == false)
    #expect(state.heard(.connected(stopped))?.askPictureAgain == true)
  }

  @Test("a reconnect that said the Mac locked and dropped before drawing keeps it locked over the picture before it")
  func secondDropKeepsTheLock() {
    var desktop = Watching.sample()
    desktop.pictureShown = true
    var lockScreen = Watching.sample()
    lockScreen.pictureShown = false
    lockScreen.locked = true
    var state = VisitState.open()
    _ = state.connected(desktop)
    state.retry(from: desktop)
    _ = state.connected(lockScreen)
    state.retry(from: lockScreen)
    #expect(state.watched?.locked == true)
  }

  @Test("a reconnect never offers the password box until the new session says this device may unlock the Mac")
  func reconnectClosesTheBox() {
    var lockScreen = Watching.sample()
    lockScreen.locked = true
    lockScreen.mayUnlock = true
    var state = VisitState.open()
    _ = state.connected(lockScreen)
    state.unlockTry = .stillLocked
    state.retry(from: lockScreen)
    #expect(state.watched?.locked == true)
    #expect(state.watched?.mayUnlock == false)
    #expect(state.unlockTry == .ready)
  }
}
