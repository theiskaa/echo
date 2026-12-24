import EchoFront
import EchoLink
import EchoTestClock
import EchoTestSupport

@testable import EchoMobile

extension StageController {
  static func studio(on link: EchoLink.Link, choices: PreferenceStore, clock: ManualClock) async throws
    -> StageController
  {
    let identity = Identity.sample("iPad")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    try await store.remember(
      PairedMac(name: "Studio", address: "Studio.local", key: .sample("Studio"), mayConnectHere: false)
    )
    return StageController(
      device: ThisDevice(identity: identity, store: store),
      kind: .iPad,
      preferences: MobilePreferences(choices, kind: .iPad),
      seams: .test(clock: clock, dial: { _, _, _, _, _ throws(LinkError) in link }),
      uncover: {},
      openPalette: {},
      onChange: {}
    )
  }
}
