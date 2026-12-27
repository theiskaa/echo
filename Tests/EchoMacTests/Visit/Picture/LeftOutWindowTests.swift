import Testing

@testable import EchoHost
@testable import EchoMac

/// When a visit's window goes back into the picture this Mac shares, over refreshes the test steps.
@MainActor
struct LeftOutWindowTests {
  private let hidden = HiddenWindows()
  private let refreshes = ManualRefreshes()
  private let window = MovingWindow()
  private let leftOut: LeftOutWindow

  init() {
    leftOut = LeftOutWindow(hidden, screen: refreshes.seam)
    leftOut.leaveOut(window) {}
  }

  @Test("the window goes back only on the second refresh after a visit, and then follows the screen no more")
  func secondRefresh() {
    leftOut.putBack()
    #expect(!hidden.numbers.isEmpty)
    refreshes.refresh(after: .milliseconds(16))
    #expect(!hidden.numbers.isEmpty)
    refreshes.refresh(after: .milliseconds(16))
    #expect(hidden.numbers.isEmpty)
    #expect(refreshes.following == 0)
  }

  @Test("a visit that begins before the window went back keeps it left out")
  func nextVisit() {
    leftOut.putBack()
    refreshes.refresh(after: .milliseconds(16))
    leftOut.leaveOut(window) {}
    refreshes.refresh(after: .milliseconds(16))
    refreshes.refresh(after: .milliseconds(16))
    #expect(!hidden.numbers.isEmpty)
  }

  @Test("a window not on the screen, whose refreshes never come, goes back at once")
  func offScreen() {
    window.shown = false
    leftOut.putBack()
    #expect(hidden.numbers.isEmpty)
  }
}
