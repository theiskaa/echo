import Testing

@testable import EchoMac

@MainActor
struct LaunchTests {
  @Test("a launch at login opens nothing")
  func atLogin() {
    #expect(Launch.opening(atLogin: true, resumesGuide: false, reopened: false) == .menuBarOnly)
  }

  @Test("a login launch that first undoes an update still opens only the menu bar item")
  func atLoginAfterUndoing() async {
    // The launch event is current only until the launch has been handled, as AppKit has it.
    var isHandling = true
    let opened: Launch? = await withCheckedContinuation { opened in
      UpdateLaunch.begin(
        isAtLogin: { isHandling },
        earlier: { nil },
        another: { false },
        recover: { .start(nil) },
        start: { atLogin, _ in
          opened.resume(returning: Launch.opening(atLogin: atLogin, resumesGuide: false, reopened: false))
        },
        quit: { opened.resume(returning: nil) }
      )
      isHandling = false
    }
    #expect(opened == .menuBarOnly)
  }

  @Test("an ordinary launch beside a running copy brings that copy forward and quits", .timeLimit(.minutes(1)))
  func besideRunningCopy() async {
    #expect(await launched(atLogin: false, besideOneThatStays: true) == ["forward", "quit"])
  }

  @Test("a launch at login beside a running copy only quits, bringing no window forward", .timeLimit(.minutes(1)))
  func atLoginBesideRunningCopy() async {
    #expect(await launched(atLogin: true, besideOneThatStays: true) == ["quit"])
  }

  @Test(
    "a launch beside a copy on its way out starts once that one has ended, so this Mac is never left with no Echo",
    .timeLimit(.minutes(1))
  )
  func besideCopyOnItsWayOut() async {
    #expect(await launched(atLogin: false, besideOneThatStays: false) == ["forward", "recover", "start"])
    #expect(await launched(atLogin: true, besideOneThatStays: false) == ["recover", "start"])
  }

  // What a copy does, in order, that finds another running and an update left unfinished as it launches. The other
  // copy ends as soon as its end is waited for, or runs on past the longest wait; a third look finds none, so a launch
  // that never decides fails its test rather than look for ever.
  private func launched(atLogin: Bool, besideOneThatStays stays: Bool) async -> [String] {
    var done: [String] = []
    var runs = true
    var looks = 0
    let (limit, passes) = AsyncStream<Void>.makeStream()
    let (running, end) = AsyncStream<Void>.makeStream()
    let other = EarlierCopy(pid: 1) {
      done.append("forward")
    } ended: {
      guard stays else {
        runs = false
        return
      }
      passes.finish()
      for await _ in running {}
    }
    await withCheckedContinuation { ended in
      UpdateLaunch.begin(
        isAtLogin: { atLogin },
        earlier: {
          looks += 1
          return runs && looks < 3 ? other : nil
        },
        another: { runs },
        recover: {
          done.append("recover")
          return .start(nil)
        },
        pause: {
          #expect($0 > AppDelegate.quitLimit)
          for await _ in limit {}
        },
        start: { _, _ in
          done.append("start")
          ended.resume()
        },
        quit: {
          done.append("quit")
          ended.resume()
        }
      )
    }
    end.finish()
    return done
  }

  @Test("a launch by the person opens the window with the splash")
  func byThePerson() {
    #expect(Launch.opening(atLogin: false, resumesGuide: false, reopened: false) == .window(splash: true))
  }

  @Test("a copy Echo opened in its own place opens the window with no splash")
  func reopened() {
    #expect(Launch.opening(atLogin: false, resumesGuide: false, reopened: true) == .window(splash: false))
  }

  @Test("a copy that picks a guide up goes back to the window the guide came from")
  func resumesGuide() {
    #expect(Launch.opening(atLogin: false, resumesGuide: true, reopened: false) == .guide)
    #expect(Launch.opening(atLogin: false, resumesGuide: true, reopened: true) == .guide)
  }
}
