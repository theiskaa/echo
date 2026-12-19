import EchoTestSupport
import EchoWire
import Foundation
import Security
import Synchronization
import Testing

@testable import EchoLink

struct PairedMacsConfirmedTests {
  private let home = PairedMac(
    name: "home",
    address: "home",
    key: KeyHash(bytes: Data(repeating: 2, count: 32)),
    mayConnectHere: true
  )
  private let work = PairedMac(
    name: "work",
    address: "work",
    key: KeyHash(bytes: Data(repeating: 1, count: 32)),
    mayConnectHere: true
  )

  @Test("a Mac taken back in another copy of Echo whose serial couldn't be recorded is not let in by this one")
  func serialUnrecordedElsewhere() async throws {
    let recording = Atomic(true)
    let seal = try Self.seal(recording: { recording.load(ordering: .relaxed) }, reading: { $0 })
    let keeping = ListKeeping.unsaved()
    let forgetting = PairedMacsStore(keeping: keeping, seal: seal)
    try await forgetting.remember(work)
    let letting = PairedMacsStore(keeping: keeping, seal: seal)
    #expect(await letting.mac(with: work.key)?.mayConnectHere == true)
    recording.store(false, ordering: .relaxed)
    try await forgetting.stopAllowing(work.key)
    #expect(await letting.confirmed(work.key)?.mayConnectHere == false)
    #expect(!letting.allowedHere.contains(work.key))
  }

  @Test("while the newest serial can't be read no Mac is let in from a list read before, and once it can, it is again")
  func serialUnreadable() async throws {
    let unreadable = Atomic(false)
    let seal = try Self.seal(recording: { true }, reading: { unreadable.load(ordering: .relaxed) ? nil : $0 })
    let store = PairedMacsStore(keeping: .unsaved(), seal: seal)
    try await store.remember(work)
    unreadable.store(true, ordering: .relaxed)
    #expect(await store.mac(with: work.key) == nil)
    #expect(await store.confirmed(work.key) == nil)
    #expect(!store.allowedHere.contains(work.key))
    unreadable.store(false, ordering: .relaxed)
    #expect(await store.confirmed(work.key) == work)
  }

  @Test("a change in one copy of Echo never puts back a Mac another took back whose serial couldn't be recorded")
  func changeAfterUnrecorded() async throws {
    let recording = Atomic(true)
    let seal = try Self.seal(recording: { recording.load(ordering: .relaxed) }, reading: { $0 })
    let keeping = ListKeeping.unsaved()
    let forgetting = PairedMacsStore(keeping: keeping, seal: seal)
    try await forgetting.remember(work)
    let changing = PairedMacsStore(keeping: keeping, seal: seal)
    #expect(await changing.mac(with: work.key)?.mayConnectHere == true)
    recording.store(false, ordering: .relaxed)
    try await forgetting.stopAllowing(work.key)
    recording.store(true, ordering: .relaxed)
    try await changing.remember(home)
    let reread = PairedMacsStore(keeping: keeping, seal: seal)
    #expect(await reread.confirmed(work.key)?.mayConnectHere != true)
    #expect(await reread.confirmed(home.key) == home)
  }

  @Test("a list found lost while Echo runs is never saved over, so the next launch says it")
  func lostWhileRunning() async throws {
    let seal = try Self.seal(recording: { true }, reading: { $0 })
    let kept = ListKeeping.unsaved()
    let spoilt = Atomic(false)
    let keeping = ListKeeping(
      read: { spoilt.load(ordering: .relaxed) ? .found(Data("spoilt".utf8)) : kept.read() },
      write: kept.write
    )
    let store = PairedMacsStore(keeping: keeping, seal: seal)
    try await store.remember(work)
    spoilt.store(true, ordering: .relaxed)
    #expect(await store.confirmed(work.key) == nil)
    #expect(await store.mac(with: work.key) == nil)
    await #expect(throws: LinkError.pairedMacsUnsaved) {
      try await store.remember(home)
    }
    spoilt.store(false, ordering: .relaxed)
    let relaunched = PairedMacsStore(keeping: keeping, seal: seal)
    #expect(await relaunched.confirmed(work.key) == work)
  }

  @Test("letting a lost list go never wipes a list another copy saved since whose serial couldn't be recorded")
  func acceptLossAfterUnrecorded() async throws {
    let recording = Atomic(true)
    let seal = try Self.seal(recording: { recording.load(ordering: .relaxed) }, reading: { $0 })
    try PairedMacs([work])
      .save(to: .unsaved(), seal: seal, after: seal.latest ?? 0)
    let keeping = ListKeeping.unsaved()
    let store = PairedMacsStore(keeping: keeping, seal: seal)
    #expect(store.loss != nil)
    recording.store(false, ordering: .relaxed)
    try PairedMacs([home])
      .save(to: keeping, seal: seal, after: seal.latest ?? 0)
    recording.store(true, ordering: .relaxed)
    await store.acceptLoss()
    let relaunched = PairedMacsStore(keeping: keeping, seal: seal)
    #expect(await relaunched.confirmed(home.key) == home)
  }

  @Test("a list saved under a serial that couldn't be recorded is never gone by while the serial can't be read")
  func unconfirmedThenUnreadable() async throws {
    let recording = Atomic(true)
    let readable = Atomic(true)
    let seal = try Self.seal(
      recording: { recording.load(ordering: .relaxed) },
      reading: { readable.load(ordering: .relaxed) ? $0 : nil }
    )
    let store = PairedMacsStore(keeping: .unsaved(), seal: seal)
    recording.store(false, ordering: .relaxed)
    try await store.remember(work)
    readable.store(false, ordering: .relaxed)
    #expect(await store.mac(with: work.key) == nil)
  }

  @Test("a change is refused when the list's lock file can't be opened, rather than saved without the lock")
  func lockUnopened() async throws {
    let seal = try Self.seal(recording: { true }, reading: { $0 })
    let nowhere = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
      .appending(path: "lock")
    let store = PairedMacsStore(keeping: .unsaved(), seal: seal, lock: ListLock(nowhere))
    await #expect(throws: LinkError.pairedMacsUnsaved) {
      try await store.remember(work)
    }
  }

  @Test("a Mac is remembered only while what it waits on still says so as it is saved")
  func rememberWhileStands() async throws {
    let seal = try Self.seal(recording: { true }, reading: { $0 })
    let store = PairedMacsStore(keeping: .unsaved(), seal: seal)
    #expect(try await !store.remember(work) { false })
    #expect(await store.confirmed(work.key) == nil)
    #expect(try await store.remember(work) { true })
    #expect(await store.confirmed(work.key) == work)
  }

  @Test("the list is read from the Keychain on the store's own queue, never on the threads every task shares")
  func readsOnOwnQueue() async throws {
    let mark = DispatchSpecificKey<Void>()
    let reads = Mutex<[Bool]>([])
    let record: @Sendable () -> Void = {
      reads.withLock { $0.append(DispatchQueue.getSpecific(key: mark) != nil) }
    }
    let seal = try Self.seal(
      recording: { true },
      reading: { serial in
        record()
        return serial
      }
    )
    let kept = ListKeeping.unsaved()
    let keeping = ListKeeping(
      read: {
        record()
        return kept.read()
      },
      write: kept.write
    )
    let store = PairedMacsStore(keeping: keeping, seal: seal)
    store.queue.setSpecific(key: mark, value: ())
    reads.withLock { $0.removeAll() }
    #expect(await store.confirmed(work.key) == nil)
    let onQueue = reads.withLock { $0 }
    #expect(onQueue.count >= 2)
    #expect(onQueue.allSatisfy { $0 })
  }

  @Test("a Forget here while a confirmation waits on the Keychain stands, and turns the Mac away from then on")
  func forgetWhileConfirming() async throws {
    let seal = try Self.seal(recording: { true }, reading: { $0 })
    let kept = ListKeeping.unsaved()
    let slow = Atomic(false)
    let (reading, entered) = AsyncStream<Void>.makeStream()
    let release = DispatchSemaphore(value: 0)
    let keeping = ListKeeping(
      read: {
        if slow.exchange(false, ordering: .relaxed) {
          entered.yield()
          release.wait()
        }
        return kept.read()
      },
      write: kept.write
    )
    let store = PairedMacsStore(keeping: keeping, seal: seal)
    try await store.remember(work)
    slow.store(true, ordering: .relaxed)
    async let confirming = store.confirmed(work.key)
    var waits = reading.makeAsyncIterator()
    _ = await waits.next()
    async let forgetting: Void = store.stopAllowing(work.key)
    release.signal()
    _ = await confirming
    try await forgetting
    #expect(!store.allowedHere.contains(work.key))
    #expect(await store.confirmed(work.key)?.mayConnectHere == false)
    let relaunched = PairedMacsStore(keeping: kept, seal: seal)
    #expect(await relaunched.confirmed(work.key)?.mayConnectHere == false)
  }

  private static func seal(
    recording: @escaping @Sendable () -> Bool,
    reading read: @escaping @Sendable (UInt64) -> UInt64?
  ) throws -> Seal {
    let value = Mutex<UInt64>(0)
    let counter = SealCounter(
      read: { read(value.withLock { $0 }) },
      write: { serial in
        if recording() {
          value.withLock { $0 = serial }
        }
      }
    )
    let attributes: [CFString: Any] = [kSecAttrKeyType: kSecAttrKeyTypeECSECPrimeRandom, kSecAttrKeySizeInBits: 256]
    let key = try #require(SecKeyCreateRandomKey(attributes as CFDictionary, nil))
    return try #require(Seal(privateKey: key, counter: counter))
  }
}
