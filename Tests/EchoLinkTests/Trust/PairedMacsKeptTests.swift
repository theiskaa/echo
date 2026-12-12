import EchoTestSupport
import Foundation
import Security
import Synchronization
import Testing

@testable import EchoLink

struct PairedMacsKeptTests {
  private let work = PairedMac(
    name: "work",
    address: "work",
    key: KeyHash(bytes: Data(repeating: 1, count: 32)),
    mayConnectHere: true
  )
  private let home = PairedMac(
    name: "home",
    address: "home",
    key: KeyHash(bytes: Data(repeating: 2, count: 32)),
    mayConnectHere: true
  )

  @Test("reading the kept list writes nothing, even where the store would record a serial that was never kept")
  func writesNothing() throws {
    let attributes: [CFString: Any] = [kSecAttrKeyType: kSecAttrKeyTypeECSECPrimeRandom, kSecAttrKeySizeInBits: 256]
    let key = try #require(SecKeyCreateRandomKey(attributes as CFDictionary, nil))
    let kept = ListKeeping.unsaved()
    try PairedMacs([work])
      .save(to: kept, seal: try #require(Seal(privateKey: key, counter: .unsaved())), after: 0)
    let writes = Mutex(0)
    let keeping = ListKeeping(read: kept.read, write: { _ in writes.withLock { $0 += 1 } })
    let counter = SealCounter(read: { 0 }, write: { _ in writes.withLock { $0 += 1 } })
    let seal = try #require(Seal(privateKey: key, counter: counter))
    #expect(PairedMacsStore.kept(keeping: keeping, seal: seal) == [work])
    #expect(writes.withLock { $0 } == 0)
  }

  @Test("the seal the kept list is read by can sign nothing, so no list can be saved under it")
  func readingSealSavesNothing() throws {
    let seal = TestSeal.make()
    let keeping = ListKeeping.unsaved()
    let saved = try PairedMacs([work])
      .save(to: keeping, seal: seal, after: 0)
    let before = keeping.read()
    #expect(throws: LinkError.pairedMacsUnsaved) {
      try PairedMacs([work, home])
        .save(to: keeping, seal: seal.readOnly, after: saved)
    }
    #expect(keeping.read() == before)
    #expect(seal.latest == saved)
    #expect(PairedMacsStore.kept(keeping: keeping, seal: seal) == [work])
  }

  @Test("a list this device didn't sign gives no Macs")
  func anotherKey() throws {
    let keeping = ListKeeping.unsaved()
    try PairedMacs([work])
      .save(to: keeping, seal: TestSeal.make(), after: 0)
    #expect(PairedMacsStore.kept(keeping: keeping, seal: TestSeal.make()).isEmpty)
  }

  @Test("a list older than the newest saved, as one put back from before a Mac was forgotten, gives no Macs")
  func putBack() throws {
    let seal = TestSeal.make()
    let keeping = ListKeeping.unsaved()
    let first = try PairedMacs([work, home])
      .save(to: keeping, seal: seal, after: 0)
    guard case .found(let before) = keeping.read() else {
      Issue.record("the list wasn't kept")
      return
    }
    try PairedMacs([home])
      .save(to: keeping, seal: seal, after: first)
    #expect(PairedMacsStore.kept(keeping: keeping, seal: seal) == [home])
    try keeping.write(before)
    #expect(PairedMacsStore.kept(keeping: keeping, seal: seal).isEmpty)
  }

  @Test("while the Keychain can't say what it holds there are no Macs")
  func unreadable() {
    let keeping = ListKeeping(read: { .unreadable }, write: { _ in })
    #expect(PairedMacsStore.kept(keeping: keeping, seal: TestSeal.make()).isEmpty)
  }
}
