import EchoFront
import EchoFrontTestSupport
import EchoHost
import EchoTestClock
import EchoTestSupport
import Foundation
import Testing

@testable import EchoMac

/// The banner, at the times it is given, its card never shown.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct BannerControllerTests {
  @Test("Allow counts from 700 ms after the banner showed the question, however it changed since")
  func settles() async {
    let preferences = Preferences(PreferenceStore.inMemory())
    let echo = EchoController.keyless(preferences)
    let steps = CardSteps()
    let asked = Told<String>()
    var now = Date(timeIntervalSinceReferenceDate: 0)
    let banner = BannerController(
      handler: .bare(preferences, echo: echo),
      onScreen: steps.onScreen,
      clock: ManualClock(),
      now: { now },
      confirm: {
        asked.record($0)
        return false
      }
    )
    var host = HostState.using(controls: false)
    await echo.heard(host)
    await steps.shown(1)
    now += 5
    host.askingToHear = 1
    await echo.heard(host)
    await steps.shown(2)
    now += 0.699
    banner.handle(.hear(true, ask: 1))
    // A press that counted would have asked the owner before the banner shows this.
    host.viewerMayControl = true
    await echo.heard(host)
    await steps.shown(3)
    #expect(asked.all.isEmpty)
    now += 0.001
    banner.handle(.hear(true, ask: 1))
    await asked.until { !asked.all.isEmpty }
  }
}
