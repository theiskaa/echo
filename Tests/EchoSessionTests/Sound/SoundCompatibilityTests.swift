import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoHost
@testable import EchoViewer

/// Sound is asked only of a shared Mac that welcomed the viewer again and answered only to a viewer that asked, so
/// neither ever sends the other a kind a build from before would end the session on; a Mac that welcomes again but has
/// no sound drops the ask, and the viewer stops waiting on its own.
@Suite(.timeLimit(.minutes(1)))
struct SoundCompatibilityTests {
  private let seal = TestSeal.make()

  private func session(clock: ManualClock, states: Recorder<ViewerState>) -> ViewerSession {
    ViewerSession(
      identity: Identity.sample("iPhone"),
      name: "iPhone",
      device: .iPhone,
      store: PairedMacsStore(keeping: .unsaved(), seal: seal),
      clock: clock,
      copied: { _ in },
      dial: { _, _, _, _, _ async throws(LinkError) in throw .closed },
      awake: .activities,
      report: { states.record($0) }
    )
  }

  private static func visit(_ link: Link, with session: ViewerSession) async throws(LinkError) {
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
    try await session.run(link, name: "work")
  }

  // Whether the session has a display's picture, beside which sound may be asked.
  private static func picturing(_ states: Recorder<ViewerState>) -> Bool {
    guard case .connected(let watching) = states.last else {
      return false
    }
    return watching.soundMayPlay
  }

  private static func sound(_ states: Recorder<ViewerState>) -> SoundStanding? {
    guard case .connected(let watching) = states.last else {
      return nil
    }
    return watching.sound
  }

  @Test("a viewer never asks the oldest shared Mac it must work with, and a press there leaves sound unavailable")
  func olderMacNeverAsked() async throws {
    let (viewer, host, close, _, _) = Link.rawPair(
      viewer: KeyHash.sample("iPhone"),
      host: KeyHash.sample("work"),
      hostReads: OlderBuild.controlKinds,
      hostInputReads: OlderBuild.inputKinds
    )
    let states = Recorder<ViewerState>()
    let session = session(clock: ManualClock(), states: states)
    async let watching: Void? = try? Self.visit(viewer, with: session)
    // That build welcomes once, then its session speaks.
    try await host.welcome(as: "work")
    try await host.control.send(.routes(Routes(firstOf: [])))
    // Sound is asked only beside a display's picture.
    try await host.control.send(.displays(Displays(firstOf: [Capturing.shownDisplay])))
    await eventually { Self.sound(states) == .off && Self.picturing(states) }
    session.wantSound(true)
    await eventually { Self.sound(states) == .unavailable }
    // Read as that build reads, past the press: an ask would be refused here, and the test end on it.
    try await host.control.send(.clockProbe(ClockProbe(id: 9, sent: 1)))
    var answered = false
    while !answered {
      if case .clockReply(let reply) = try await host.control.receive() {
        answered = reply.id == 9
      }
    }
    close()
    _ = await watching
  }

  @Test("a shared Mac that welcomes again but has no sound drops the ask, and the viewer stops waiting, still in")
  func secondWelcomeWithoutSound() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: KeyHash.sample("work"))
    let clock = ManualClock()
    let states = Recorder<ViewerState>()
    let session = session(clock: clock, states: states)
    async let watching: Void? = try? Self.visit(viewer, with: session)
    try await host.welcome(as: "work")
    try await host.welcomeAgain(as: "work")
    try await host.control.send(.displays(Displays(firstOf: [Capturing.shownDisplay])))
    // It reads every message and answers only probes, as a build that drops kinds it doesn't know.
    host.answer()
    await eventually { Self.sound(states) == .off && Self.picturing(states) }
    session.wantSound(true)
    await eventually { Self.sound(states) == .starting }
    // The wait for its answer runs out in steps, each answered, so the link never looks silent.
    for _ in 0..<30 where Self.sound(states) != .unavailable {
      clock.advance(by: .milliseconds(100))
      await settle()
    }
    #expect(Self.sound(states) == .unavailable)
    #expect(!host.hasEnded)
    close()
    _ = await watching
  }
}
