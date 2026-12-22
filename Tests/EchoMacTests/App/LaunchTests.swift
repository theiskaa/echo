import Testing

@testable import EchoMac

@MainActor
struct LaunchTests {
  @Test("a launch at login opens nothing")
  func atLogin() {
    #expect(Launch.opening(atLogin: true, setupDone: true, resumesGuide: false) == .menuBarOnly)
  }

  @Test("a login launch that first undoes an update still opens only the menu bar item")
  func atLoginAfterUndoing() async {
    // The launch event is current only until the launch has been handled, as AppKit has it.
    var isHandling = true
    let opened: Launch? = await withCheckedContinuation { opened in
      UpdateLaunch.begin(
        isAtLogin: { isHandling },
        recover: { .start(nil) },
        start: { atLogin, _ in
          opened.resume(returning: Launch.opening(atLogin: atLogin, setupDone: true, resumesGuide: false))
        },
        quit: { opened.resume(returning: nil) }
      )
      isHandling = false
    }
    #expect(opened == .menuBarOnly)
  }

  @Test("a first launch opens Setup alone")
  func firstLaunch() {
    #expect(Launch.opening(atLogin: false, setupDone: false, resumesGuide: false) == .setup)
  }

  @Test("a launch by the person opens the window")
  func byThePerson() {
    #expect(Launch.opening(atLogin: false, setupDone: true, resumesGuide: false) == .window)
  }

  @Test("a reopened copy goes back to the window the guide came from")
  func reopened() {
    #expect(Launch.opening(atLogin: false, setupDone: false, resumesGuide: true) == .guide)
    #expect(Launch.opening(atLogin: false, setupDone: true, resumesGuide: true) == .guide)
  }
}
