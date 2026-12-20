import EchoTestSupport
import Security
import Synchronization
import Testing

@testable import EchoHost
@testable import EchoLink

extension HostServiceTests {
  @Test(
    "a Mac remembered as it is let in, then forgotten before its session starts, gets no session",
    .timeLimit(.minutes(1))
  )
  func forgottenBeforeSeat() async throws {
    let reached = Ending()
    let gate = Ending()
    let (service, _, _, states) = try make(beforePosting: {
      reached.finish()
      await gate.wait()
    })
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    async let entered = try? Self.enter(viewer, knowsMac: false)
    await service.decide(true, id: try await waitForRequest(states), control: true, remember: true)
    await reached.wait()
    try await service.stopAllowing(viewerKey)
    gate.finish()
    _ = await entered
    close()
    await served
    #expect(states.all.allSatisfy { $0.viewer == nil })
  }

  @Test(
    "a Mac another copy of Echo allowed since this one read the list is asked about with its code, then connects as paired",
    .timeLimit(.minutes(1))
  )
  func allowedElsewhere() async throws {
    let keeping = ListKeeping.unsaved()
    let seal = TestSeal.make()
    let (service, store, _, states) = try make(keeping: keeping, seal: seal)
    let elsewhere = PairedMacsStore(keeping: keeping, seal: seal)
    try await elsewhere.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let first = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let servedFirst: Void = service.serve(first.host)
    async let enteredFirst = try? Self.enter(first.viewer, knowsMac: false)
    await service.decide(false, id: try await waitForRequest(states), control: false, remember: false)
    #expect(await enteredFirst == nil)
    first.close()
    await servedFirst
    #expect(store.allowedHere.contains(viewerKey))
    let again = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let servedAgain: Void = service.serve(again.host)
    let asked = states.all.count { $0.request != nil }
    #expect(try await Self.enter(again.viewer) == "work")
    await eventually { states.last?.viewer != nil }
    #expect(states.all.count { $0.request != nil } == asked)
    again.close()
    await servedAgain
  }

  @Test(
    "a Remember chosen for a Mac forgotten here since it was asked about is never saved, and the Mac isn't let in",
    .timeLimit(.minutes(1))
  )
  func forgottenWhileAsked() async throws {
    let (service, store, _, states) = try make()
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    async let entered = try? Self.enter(viewer, knowsMac: false)
    let id = try await waitForRequest(states)
    try await service.stopAllowing(viewerKey)
    await service.decide(true, id: id, control: true, remember: true)
    #expect(await entered == nil)
    close()
    await served
    #expect(await store.confirmed(viewerKey) == nil)
    #expect(states.all.allSatisfy { $0.viewer == nil })
  }

  @Test(
    "a Mac saved as it is let in, whose leave to control the list takes back before its session starts, only watches",
    .timeLimit(.minutes(1))
  )
  func savedControlTakenBeforeSeat() async throws {
    let gate = Ending()
    let reached = Ending()
    let (service, store, _, states) = try make(beforePosting: {
      reached.finish()
      await gate.wait()
    })
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    async let entered = try? Self.enter(viewer, knowsMac: false)
    await service.decide(true, id: try await waitForRequest(states), control: true, remember: true)
    await reached.wait()
    try await store.remember(
      PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true, mayControl: false)
    )
    gate.finish()
    #expect(await entered == "work")
    await eventually { states.last?.viewer != nil }
    #expect(states.last?.viewerMayControl == false)
    close()
    await served
  }

  @Test(
    "a Mac allowed this once to control, whatever the list says of it meanwhile, controls",
    .timeLimit(.minutes(1))
  )
  func onceControls() async throws {
    let gate = Ending()
    let reached = Ending()
    let (service, store, _, states) = try make(beforePosting: {
      reached.finish()
      await gate.wait()
    })
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    async let entered = try? Self.enter(viewer, knowsMac: false)
    await service.decide(true, id: try await waitForRequest(states), control: true, remember: false)
    await reached.wait()
    try await store.remember(
      PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true, mayControl: false)
    )
    gate.finish()
    #expect(await entered == "work")
    await eventually { states.last?.viewer != nil }
    #expect(states.last?.viewerMayControl == true)
    close()
    await served
  }

  @Test(
    "a Mac whose leave to control is taken back before its session starts only watches",
    .timeLimit(.minutes(1))
  )
  func controlTakenBeforeSeat() async throws {
    let gate = Ending()
    let reached = Ending()
    let (service, store, _, states) = try make(beforePosting: {
      reached.finish()
      await gate.wait()
    })
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    async let entered = try? Self.enter(viewer)
    await reached.wait()
    try await store.remember(
      PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true, mayControl: false)
    )
    gate.finish()
    #expect(await entered == "work")
    await eventually { states.last?.viewer != nil }
    #expect(states.last?.viewerMayControl == false)
    close()
    await served
  }

  @Test(
    "a Mac forgotten here while it is let in gets no session, though it is allowed again by the time it would start",
    .timeLimit(.minutes(1))
  )
  func forgottenAndBackBeforeSeat() async throws {
    let gate = Ending()
    let reached = Ending()
    let (service, store, _, states) = try make(beforePosting: {
      reached.finish()
      await gate.wait()
    })
    let home = PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true)
    try await store.remember(home)
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    async let entered = try? Self.enter(viewer)
    await reached.wait()
    try await service.stopAllowing(viewerKey)
    try await store.remember(home)
    gate.finish()
    _ = await entered
    close()
    await served
    #expect(states.all.allSatisfy { $0.viewer == nil })
  }

  @Test(
    "a device allowed to unlock as it is paired is remembered so, and one allowed only to watch is not",
    .timeLimit(.minutes(1))
  )
  func unlockChosenAtPairing() async throws {
    let (service, store, _, states) = try make()
    let watcherKey = KeyHash.sample("watcher")
    for (key, control) in [(viewerKey, true), (watcherKey, false)] {
      let (viewer, host, close) = Link.memoryPair(viewer: key, host: hostKey)
      async let served: Void = service.serve(host)
      async let entered = try? Self.enter(viewer, knowsMac: false)
      await service.decide(true, id: try await waitForRequest(states), control: control, remember: true, unlock: true)
      #expect(await entered == "work")
      close()
      await served
    }
    #expect(await store.confirmed(viewerKey)?.mayUnlock == true)
    #expect(await store.confirmed(watcherKey)?.mayUnlock == false)
  }

  @Test(
    "a device allowed to hear as it is paired is remembered so, and one left off stays unanswered, to be asked later",
    .timeLimit(.minutes(1))
  )
  func hearChosenAtPairing() async throws {
    let (service, store, _, states) = try make()
    let quietKey = KeyHash.sample("quiet")
    for (key, hear) in [(viewerKey, true), (quietKey, false)] {
      let (viewer, host, close) = Link.memoryPair(viewer: key, host: hostKey)
      async let served: Void = service.serve(host)
      async let entered = try? Self.enter(viewer, knowsMac: false)
      await service.decide(true, id: try await waitForRequest(states), control: true, remember: true, hear: hear)
      #expect(await entered == "work")
      close()
      await served
    }
    #expect(await store.confirmed(viewerKey)?.mayHear == true)
    #expect(await store.confirmed(quietKey)?.mayHear == nil)
  }

  @Test("a device the person turned Unlock off for may not unlock this Mac until that is saved, whatever was saved")
  func unlockClosedUntilSaved() async throws {
    let (service, _, _, _) = try make()
    var saved = PairedMac(name: "iPhone", address: nil, key: viewerKey, mayConnectHere: true)
    saved.mayUnlock = true
    #expect(await service.mayUnlock(viewerKey, saved: saved))
    await service.closeUnlock(viewerKey)
    #expect(await !service.mayUnlock(viewerKey, saved: saved))
    try await service.letUnlock(viewerKey, false)
    #expect(await service.mayUnlock(viewerKey, saved: saved))
  }

  @Test(
    "Macs the list doesn't allow read the saved list only as one of them is asked about, one at a time",
    .timeLimit(.minutes(1))
  )
  func strangersDontRead() async throws {
    let reads = Atomic(0)
    let seal = try Self.seal { reads.add(1, ordering: .relaxed) }
    let (service, _, _, states) = try make(seal: seal)
    let before = reads.load(ordering: .relaxed)
    let strangers = (0..<5)
      .map { Link.memoryPair(viewer: KeyHash.sample("stranger \($0)"), host: hostKey) }
    await withTaskGroup(of: Void.self) { group in
      for stranger in strangers {
        group.addTask { await service.serve(stranger.host) }
        group.addTask { _ = try? await Self.enter(stranger.viewer, knowsMac: false) }
      }
      _ = try? await waitForRequest(states)
      for stranger in strangers {
        stranger.close()
      }
    }
    // The one asked about read it whole: the serial, then the list with the serial again.
    let read = reads.load(ordering: .relaxed) - before
    #expect(read >= 1 && read <= 2)
  }

  // A seal whose newest serial lives in memory, calling `read` each time it is read.
  private static func seal(_ read: @escaping @Sendable () -> Void) throws -> Seal {
    let value = Mutex<UInt64>(0)
    let counter = SealCounter(
      read: {
        read()
        return value.withLock { $0 }
      },
      write: { serial in value.withLock { $0 = serial } }
    )
    let attributes: [CFString: Any] = [kSecAttrKeyType: kSecAttrKeyTypeECSECPrimeRandom, kSecAttrKeySizeInBits: 256]
    let key = try #require(SecKeyCreateRandomKey(attributes as CFDictionary, nil))
    return try #require(Seal(privateKey: key, counter: counter))
  }
}
