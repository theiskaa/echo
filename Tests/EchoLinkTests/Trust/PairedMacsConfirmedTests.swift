import EchoTestSupport
import EchoWire
import Foundation
import Security
import Synchronization
import Testing

@testable import EchoLink

struct PairedMacsConfirmedTests {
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
