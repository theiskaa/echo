import EchoTestSupport
import Synchronization
import Testing

@testable import EchoHost
@testable import EchoLink

extension HostServiceTests {
  @Test(
    "once this Mac keeps too much the person hears it at once, while the session running goes on",
    .timeLimit(.minutes(1))
  )
  func fullHeardAtOnce() async throws {
    let full = Ending()
    let (service, store, _, states) = try make(full: full)
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let running = Task { try await service.run() }
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    _ = try await Self.enter(viewer)
    await eventually { states.last?.viewer != nil }
    full.finish()
    await eventually { states.last?.problem == .overfull }
    #expect(states.last?.isFull == true)
    #expect(states.last?.viewer != nil)
    close()
    await served
    running.cancel()
    _ = await running.result
  }

  @Test(
    "a Mac asking as this Mac fills is told no at once, not once the person's minute is up",
    .timeLimit(.minutes(1))
  )
  func fullAnswersPrompt() async throws {
    let full = Ending()
    let (service, _, _, states) = try make(full: full)
    let running = Task { try await service.run() }
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    async let entered = try? Self.enter(viewer, knowsMac: false)
    _ = try await waitForRequest(states)
    full.finish()
    #expect(await entered == nil)
    #expect(states.last?.request == nil)
    close()
    await served
    running.cancel()
    _ = await running.result
  }

  @Test("no session starts once this Mac keeps too much, and no Mac is asked about", .timeLimit(.minutes(1)))
  func noneInOnceFull() async throws {
    let full = Ending()
    let (service, store, _, states) = try make(full: full)
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    full.finish()
    let paired = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let servedPaired: Void = service.serve(paired.host)
    _ = try? await Self.enter(paired.viewer)
    paired.close()
    await servedPaired
    let stranger = Link.memoryPair(viewer: KeyHash.sample("stranger"), host: hostKey)
    async let servedStranger: Void = service.serve(stranger.host)
    #expect(await (try? Self.enter(stranger.viewer, knowsMac: false)) == nil)
    stranger.close()
    await servedStranger
    #expect(states.all.allSatisfy { $0.viewer == nil && $0.request == nil })
  }

  @Test(
    "a Mac whose exchange began before this Mac filled is told no as it would be asked about, and no prompt shows",
    .timeLimit(.minutes(1))
  )
  func noPromptOnceFull() async throws {
    let full = Ending()
    let (service, _, _, states) = try make(full: full)
    full.finish()
    let request = PairingRequest(name: "Home", code: SampleCode.code, device: .mac)
    #expect(!(await service.ask(request, 1, from: viewerKey)))
    #expect(states.all.allSatisfy { $0.request == nil })
  }

  @Test(
    "a Mac allowed as this Mac fills is told no, whatever the person answered",
    .timeLimit(.minutes(1))
  )
  func allowedAsItFills() async throws {
    let full = Ending()
    let (service, _, _, states) = try make(full: full)
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    async let entered = try? Self.enter(viewer, knowsMac: false)
    let id = try await waitForRequest(states)
    full.finish()
    await service.decide(true, id: id, control: true, remember: false)
    #expect(await entered == nil)
    close()
    await served
    #expect(states.all.allSatisfy { $0.viewer == nil })
  }

  @Test(
    "a Mac the person allowed and asked to remember is never saved once this Mac fills as it would be",
    .timeLimit(.minutes(1))
  )
  func rememberedAsItFills() async throws {
    let full = Ending()
    let filling = Atomic(false)
    let kept = ListKeeping.unsaved()
    // The list is read as the Mac is about to be saved: this Mac fills right then.
    let keeping = ListKeeping(
      read: {
        if filling.load(ordering: .relaxed) {
          full.finish()
        }
        return kept.read()
      },
      write: kept.write
    )
    let (service, store, _, states) = try make(full: full, keeping: keeping)
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    async let entered = try? Self.enter(viewer, knowsMac: false)
    let id = try await waitForRequest(states)
    filling.store(true, ordering: .relaxed)
    await service.decide(true, id: id, control: true, remember: true)
    #expect(await entered == nil)
    close()
    await served
    filling.store(false, ordering: .relaxed)
    #expect(await store.confirmed(viewerKey) == nil)
  }
}
