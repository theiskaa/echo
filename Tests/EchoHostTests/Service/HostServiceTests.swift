import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost

@Suite(.timeLimit(.minutes(1)))
struct HostServiceTests {
  let viewerKey = KeyHash.sample("viewer")
  let hostKey = KeyHash.sample("host")

  @Test("an unknown Mac asking brings up the code; allowed and remembered, it is saved with the choice to control")
  func allowedAndRemembered() async throws {
    let (service, store, _, states) = try make()
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    async let entered = Self.enter(viewer, knowsMac: false)
    let code = try await waitForRequest(states)
    await service.decide(true, id: code, control: false, remember: true)
    #expect(try await entered == "work")
    let saved = await store.mac(with: viewerKey)
    #expect(saved?.mayConnectHere == true)
    #expect(saved?.mayControl == false)
    await eventually { states.last?.viewer != nil }
    #expect(states.last?.viewerMayControl == false)
    close()
    await served
  }

  @Test("a Mac allowed without being remembered gets in this once and is asked again next time")
  func allowedOnce() async throws {
    let (service, store, _, states) = try make()
    try await serving(service) { (viewer: Link) async throws in
      async let entered = Self.enter(viewer, knowsMac: false)
      let code = try await waitForRequest(states)
      await service.decide(true, id: code, control: true, remember: false)
      #expect(try await entered == "work")
      #expect(await store.mac(with: viewerKey) == nil)
    }
  }

  @Test("a Mac stopped, then allowed again at the prompt, gets in: the person here chose that")
  func allowAfterStop() async throws {
    let (service, _, _, states) = try make()
    let first = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let servedFirst: Void = service.serve(first.host)
    async let enteredFirst = Self.enter(first.viewer, knowsMac: false)
    await service.decide(true, id: try await waitForRequest(states), control: true, remember: false)
    _ = try await enteredFirst
    await eventually { states.last?.viewer != nil }
    await service.stopSession()
    first.close()
    await servedFirst
    let again = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let servedAgain: Void = service.serve(again.host)
    async let enteredAgain = Self.enter(again.viewer, knowsMac: false)
    await service.decide(true, id: try await waitForRequest(states), control: true, remember: false)
    _ = try await enteredAgain
    await eventually { states.last?.viewer == "Home" }
    #expect(states.last?.viewer == "Home")
    again.close()
    await servedAgain
  }

  @Test("a decision about another code than the waiting request's is ignored")
  func boundToCode() async throws {
    let (service, store, _, states) = try make()
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    async let entered = try? Self.enter(viewer, knowsMac: false)
    let code = try await waitForRequest(states)
    await service.decide(true, id: code == "000000" ? "111111" : "000000", control: true, remember: true)
    #expect(states.last?.request?.id == code)
    #expect(await store.mac(with: viewerKey) == nil)
    await service.decide(false, id: code, control: false, remember: false)
    _ = await entered
    close()
    await served
  }

  @Test("while one Mac waits for the person, another can't take its place")
  func oneRequest() async throws {
    let (service, _, _, states) = try make()
    let first = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let second = Link.memoryPair(viewer: KeyHash(bytes: Data(repeating: 7, count: 32)), host: hostKey)
    async let servedFirst: Void = service.serve(first.host)
    async let enteredFirst = try? Self.enter(first.viewer, knowsMac: false)
    let code = try await waitForRequest(states)
    async let servedSecond: Void = service.serve(second.host)
    await #expect(throws: LinkError.declined("work")) {
      try await Self.enter(second.viewer, as: "stranger", knowsMac: false)
    }
    #expect(states.last?.request?.id == code)
    await service.decide(false, id: code, control: false, remember: false)
    _ = await enteredFirst
    first.close()
    second.close()
    await servedFirst
    await servedSecond
  }

  @Test("a Mac may ask three times a minute at most, so a code can't be tried until it matches, and again a minute on")
  func triesLimited() async throws {
    let (service, _, clock, states) = try make()
    for attempt in 0..<4 {
      let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
      async let served: Void = service.serve(host)
      if attempt < 3 {
        async let entered = try? Self.enter(viewer, knowsMac: false)
        let code = try await waitForRequest(states)
        await service.decide(false, id: code, control: false, remember: false)
        _ = await entered
      } else {
        await #expect(throws: LinkError.declined("work")) {
          try await Self.enter(viewer, knowsMac: false)
        }
      }
      close()
      await served
    }
    // A minute on, a Mac may ask again.
    clock.advance(by: .seconds(60))
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    async let entered = try? Self.enter(viewer, knowsMac: false)
    let code = try await waitForRequest(states)
    await service.decide(false, id: code, control: false, remember: false)
    _ = await entered
    close()
    await served
  }

  @Test("a request nobody answers is withdrawn after a minute")
  func expires() async throws {
    let (service, _, clock, states) = try make()
    try await serving(service) { viewer in
      async let entered = try? Self.enter(viewer, knowsMac: false)
      _ = try await waitForRequest(states)
      await eventually { clock.sleeping >= 1 }
      clock.advance(by: Admission.decisionWindow)
      await eventually { states.last?.request == nil }
      #expect(await entered == nil)
    }
  }

  func serving<Result>(_ service: HostService, _ test: (Link) async throws -> Result) async throws -> Result {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    let result = try await test(viewer)
    close()
    await served
    return result
  }

  func visiting<Result>(
    _ service: HostService,
    waitingFor states: Recorder<HostState>? = nil,
    _ test: (Link) async throws -> Result
  ) async throws -> Result {
    try await serving(service) { viewer in
      _ = try await Self.enter(viewer)
      if let states {
        await eventually { states.last?.viewer != nil }
      }
      return try await test(viewer)
    }
  }

  // Each session gets a screen of its own, unless the test hands one in.
  func make(
    hands: FakeHands = FakeHands(),
    screen: FakeScreen? = nil,
    screens: Recorder<FakeScreen>? = nil,
    sounding: Sounding = .none,
    locks: AsyncStream<ScreenLock> = AsyncStream { $0.finish() },
    tailnet: Tailnet? = nil,
    full: Ending = Ending(),
    keeping: ListKeeping = .unsaved(),
    seal: Seal = TestSeal.make(),
    beforePosting: @escaping @Sendable () async -> Void = {},
    states: Recorder<HostState> = Recorder<HostState>(),
    warm: @escaping @Sendable () async -> Void = {},
    listen: @escaping HostService.Listen = { _, _, _ throws(LinkError) in
      try? await ManualClock.never(.seconds(1))
      throw .closed
    }
  ) throws -> (
    HostService, PairedMacsStore, ManualClock, Recorder<HostState>
  ) {
    let identity = Identity.sample("work")
    let store = PairedMacsStore(keeping: keeping, seal: seal)
    let clock = ManualClock()
    let service = HostService(
      identity: identity,
      name: "work",
      store: store,
      advert: nil,
      tailnet: tailnet,
      clock: clock,
      machine: HostService.Machine(
        capturing: { _ in
          let made = screen ?? FakeScreen()
          screens?.record(made)
          return made.capturing
        },
        posting: {
          await beforePosting()
          return hands.posting
        },
        landing: { .refusing },
        locks: { locks },
        sounding: sounding,
        warm: warm
      ),
      listen: listen,
      full: full,
      report: { states.record($0) }
    )
    return (service, store, clock, states)
  }

  // The viewer's side of getting in on `viewer`, as a Mac named `name` whose person says the codes match.
  static func enter(
    _ viewer: Link,
    as name: String = "Home",
    device: ViewerKind = .mac,
    knowsMac: Bool = true
  ) async throws(LinkError) -> String {
    try await Admission.enter(
      viewer,
      calling: "work",
      as: name,
      device: device,
      knowsMac: knowsMac,
      pause: ManualClock.never
    ) { _ in true }
  }

  static func toldEnded(_ viewer: Link) async throws(LinkError) -> Bool {
    while true {
      if case .notice(let notice) = try await viewer.control.receive(), notice == .ended {
        return true
      }
    }
  }

  func waitForRequest(_ states: Recorder<HostState>) async throws -> String {
    await eventually { states.last?.request != nil }
    return try #require(states.last?.request?.id)
  }
}
