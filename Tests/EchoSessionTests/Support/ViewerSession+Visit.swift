import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire

@testable import EchoViewer

extension ViewerSession {
  static func sample(
    seal: Seal,
    name: String = "Home",
    device: ViewerKind = .mac,
    clock: ManualClock = ManualClock(),
    copied: @escaping @Sendable (ClipboardText) -> Void = { _ in },
    keyRepeat: (@Sendable (KeyRepeatPace) -> Void)? = nil,
    things: @escaping @Sendable (ThingsHeard) -> Void = { _ in },
    tailnetMacs: (@Sendable (KeyHash, [TailnetMac]) -> Void)? = nil,
    transfers: Transfers? = nil,
    fetches: Fetches? = nil,
    soundOutput: SoundOutput = .none,
    report: @escaping @Sendable (ViewerState) -> Void = { _ in }
  ) -> ViewerSession {
    ViewerSession(
      identity: Identity.sample(name),
      name: name,
      device: device,
      store: PairedMacsStore(keeping: .unsaved(), seal: seal),
      clock: clock,
      copied: copied,
      offered: { fetches?.offer($0, from: $1, writes: true) },
      keyRepeat: keyRepeat,
      things: things,
      tailnetMacs: tailnetMacs,
      transfers: transfers,
      fetches: fetches,
      soundOutput: soundOutput,
      dial: { _, _, _, _, _ async throws(LinkError) in throw .closed },
      awake: .activities,
      report: report
    )
  }

  /// Visits work as its paired iPhone.
  func visitWork(on link: Link) async throws(LinkError) {
    _ = try await Admission.enter(
      link,
      calling: "work",
      as: "iPhone",
      device: .iPhone,
      knowsMac: true,
      pause: ManualClock.never
    ) { _ in
      true
    }
    try await run(link, name: "work")
  }
}
