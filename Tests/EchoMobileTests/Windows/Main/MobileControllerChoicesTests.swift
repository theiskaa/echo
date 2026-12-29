import EchoFront
import EchoFrontTestSupport
import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoUI
import Testing

@testable import EchoMobile

@MainActor
struct MobileControllerChoicesTests {
  // The choices whose switches and menus stand side by side in Settings, as they are kept for the next launch.
  struct Kept: Equatable, Sendable {
    var remaps: Bool
    var zoomsToType: Bool
    var lineTyping: Bool
    var periodEscapes: Bool
    var swipeKey: SwipeKey
    var trackingSpeed: TrackingSpeed
    var leftHanded: Bool
    var talk: TalkChoice

    @MainActor
    init(_ store: PreferenceStore) {
      let preferences = MobilePreferences(store, kind: .iPad)
      remaps = preferences.remaps
      zoomsToType = preferences.zoomsToType
      lineTyping = preferences.lineTyping
      periodEscapes = preferences.periodEscapes
      swipeKey = preferences.swipeKey
      trackingSpeed = preferences.trackingSpeed
      leftHanded = preferences.padPlaces.leftHanded
      talk = preferences.talk
    }
  }

  @Test(
    "each choice in Settings is kept as chosen, and changes no other",
    arguments: [
      (.remaps(false), { @Sendable in $0.remaps.toggle() }),
      (.zoomToType(false), { @Sendable in $0.zoomsToType.toggle() }),
      (.lineTyping(true), { @Sendable in $0.lineTyping.toggle() }),
      (.periodEscapes(false), { @Sendable in $0.periodEscapes.toggle() }),
      (.swipeKey(1), { @Sendable in $0.swipeKey = .option }),
      (.trackingSpeed(4), { @Sendable in $0.trackingSpeed = .fastest }),
      (.leftHanded(true), { @Sendable in $0.leftHanded.toggle() }),
      (.talkSize(4), { @Sendable in $0.talk.size = .largest }),
    ] as [(MobileEvent, @Sendable (inout Kept) -> Void)]
  )
  func choiceKept(_ event: MobileEvent, _ change: @Sendable (inout Kept) -> Void) {
    let store = PreferenceStore.inMemory()
    let identity = Identity.sample("iPad")
    let controller = MobileController(
      device: .success(
        ThisDevice(identity: identity, store: PairedMacsStore(keeping: .unsaved(), seal: identity.seal))
      ),
      kind: .iPad,
      search: MacSearch(nearby: Nearby(macs: { [] }), tailnet: Tailnet(macs: { [] })),
      preferences: .introduced(store, kind: .iPad),
      seams: .test(clock: ManualClock(), dial: { _, _, _, _, _ throws(LinkError) in throw .closed })
    )
    var kept = Kept(store)
    change(&kept)
    controller.send(event)
    #expect(Kept(store) == kept)
  }
}
