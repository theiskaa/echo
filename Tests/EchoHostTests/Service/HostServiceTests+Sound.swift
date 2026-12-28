import EchoLink
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoHost

/// Who may hear this Mac: the person here answers for each paired Mac, once, and stops what one hears.
extension HostServiceTests {
  @Test("a paired Mac that asks to hear has the person asked; Allow is kept with it, and its session hears")
  func askedThenAllowed() async throws {
    let (hands, sound) = (FakeHands(), FakeSound())
    hands.lock(false)
    let (service, store, _, states) = try make(hands: hands, sounding: sound.sounding)
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    _ = try await Self.enter(viewer)
    try await SoundViewer.want(1, .local, on: viewer)
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 1, answer: .asking))
    await eventually { states.last?.askingToHear != nil }
    try await service.letHear(viewerKey, true)
    #expect(states.last?.askingToHear == nil)
    #expect(await store.mac(with: viewerKey)?.mayHear == true)
    guard case .configured = try await SoundViewer.answer(on: viewer).answer else {
      Issue.record("allowed, the Mac didn't set sound up")
      return
    }
    await service.endSession()
    close()
    await served
  }

  @Test(
    "a Mac let in once is never asked about, its ask denied, and Allow for its key, paired meanwhile, changes nothing"
  )
  func letInOnce() async throws {
    let (hands, sound) = (FakeHands(), FakeSound())
    hands.lock(false)
    let (service, store, _, states) = try make(hands: hands, sounding: sound.sounding)
    try await serving(service) { (viewer: Link) async throws in
      async let entered = Self.enter(viewer, knowsMac: false)
      await service.decide(true, id: try await waitForRequest(states), control: true, remember: false)
      _ = try await entered
      // As another copy of Echo would remember it while this session runs.
      try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
      try await service.letHear(viewerKey, true)
      #expect(await store.mac(with: viewerKey)?.mayHear == true)
      try await SoundViewer.want(1, .local, on: viewer)
      #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 1, answer: .denied))
      #expect(states.last?.askingToHear == nil)
      #expect(sound.counts.withLock { $0.prepared } == 0)
      await service.endSession()
    }
  }

  @Test("a no to hearing holds for a session that begins while it still waits to be saved, though the list says yes")
  func noHoldsUntilSaved() async throws {
    let (hands, sound) = (FakeHands(), FakeSound())
    hands.lock(false)
    let (service, store, _, _) = try make(hands: hands, sounding: sound.sounding)
    var paired = PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true)
    paired.mayHear = true
    try await store.remember(paired)
    await service.closeHearing(viewerKey)
    try await visiting(service) { (viewer: Link) async throws in
      try await SoundViewer.want(1, .local, on: viewer)
      #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 1, answer: .denied))
      await service.endSession()
    }
  }

  @Test("while a Mac hears this one the menu bar is told, and Stop Sound ends it until the Mac asks again")
  func stopSound() async throws {
    let (hands, sound) = (FakeHands(), FakeSound())
    hands.lock(false)
    let (service, store, _, states) = try make(hands: hands, sounding: sound.sounding)
    var paired = PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true)
    paired.mayHear = true
    try await store.remember(paired)
    try await visiting(service) { (viewer: Link) async throws in
      try await SoundViewer.listen(1, epoch: 1, on: viewer)
      #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 1, answer: .listening))
      await eventually { states.last?.viewerHears == true }
      await service.stopSound(KeyHash.sample("another"))
      #expect(try await SessionFixture.answered(probe: 9, on: viewer))
      #expect(states.last?.viewerHears == true)
      await service.stopSound(viewerKey)
      #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 1, answer: .stopped))
      await eventually { states.last?.viewerHears == false }
      try await SoundViewer.listen(2, epoch: 2, on: viewer)
      #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 2, answer: .listening))
      await service.endSession()
    }
    #expect(states.last?.viewerHears == false)
  }
}
