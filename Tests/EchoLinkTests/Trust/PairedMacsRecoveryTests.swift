import EchoTestSupport
import Foundation
import Synchronization
import Testing

@testable import EchoLink

/// How the paired list comes back from damaged, missing and behind copies, at launch and as it is read again.
struct PairedMacsRecoveryTests {
  private let seal = TestSeal.make()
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
  private let studio = PairedMac(
    name: "studio",
    address: "studio",
    key: KeyHash(bytes: Data(repeating: 3, count: 32)),
    mayConnectHere: true
  )

  // A Keychain place that holds what `kept` gives, and keeps a save by handing it to `save`.
  private static func keeping(
    _ kept: @escaping @Sendable () -> Data?,
    save: @escaping @Sendable (Data) throws(LinkError) -> Void
  ) -> ListKeeping {
    ListKeeping(
      read: {
        guard let data = kept() else {
          return .absent
        }
        return .found(data)
      },
      write: save
    )
  }

  @Test("copies another key signed in both places lose the list as damaged, and both stay as they were")
  func bothDamaged() async throws {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: folder) }
    let file = folder.appending(path: "paired-macs.json")
    let kept = Mutex<Data?>(nil)
    let keeping = Self.keeping({ kept.withLock { $0 } }, save: { data in kept.withLock { $0 = data } })
    let stranger = TestSeal.make()
    try PairedMacs([work])
      .save(to: keeping, copyingTo: ListFile(file), seal: stranger, after: 0)
    let inKeychain = kept.withLock { $0 }
    let inFile = try Data(contentsOf: file)
    let store = PairedMacsStore(keeping: keeping, seal: seal, file: file)
    #expect(store.loss == .damaged)
    #expect(await store.macs.isEmpty)
    #expect(await store.confirmed(work.key) == nil)
    #expect(kept.withLock { $0 } == inKeychain)
    #expect(try Data(contentsOf: file) == inFile)
  }

  @Test("a list gone from both copies since it was read stays until read again whole, then lets no Mac in or change")
  func goneSinceRead() async throws {
    let kept = Mutex<Data?>(nil)
    let keeping = Self.keeping({ kept.withLock { $0 } }, save: { data in kept.withLock { $0 = data } })
    let store = PairedMacsStore(keeping: keeping, seal: seal)
    try await store.remember(work)
    kept.withLock { $0 = nil }
    #expect(await store.macs == [work])
    #expect(store.allowedHere.contains(work.key))
    #expect(await store.confirmed(work.key) == nil)
    #expect(!store.allowedHere.contains(work.key))
    await #expect(throws: LinkError.pairedMacsUnsaved) {
      try await store.remember(home)
    }
    #expect(await store.macs.isEmpty)
    #expect(kept.withLock { $0 } == nil)
    #expect(PairedMacsStore(keeping: keeping, seal: seal).loss == .missing)
  }

  @Test("a loss said at launch still stands as the list is read again whole, so it may still be let go")
  func lossStandsOnReread() async throws {
    let kept = Mutex<Data?>(nil)
    let keeping = Self.keeping({ kept.withLock { $0 } }, save: { data in kept.withLock { $0 = data } })
    try PairedMacs([work])
      .save(to: .unsaved(), seal: seal, after: 0)
    let store = PairedMacsStore(keeping: keeping, seal: seal)
    #expect(store.loss == .missing)
    #expect(await store.confirmed(work.key) == nil)
    await store.acceptLoss()
    #expect(PairedMacsStore(keeping: keeping, seal: seal).loss == nil)
    #expect(await PairedMacsStore(keeping: keeping, seal: seal).macs.isEmpty)
  }

  @Test("a copy found behind as the list is read again is the list though the Keychain refuses it, and is healed later")
  func behindOnRereadUnrepaired() async throws {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: folder) }
    let file = folder.appending(path: "paired-macs.json")
    let kept = Mutex<Data?>(nil)
    let refusing = Mutex(false)
    let writes = Mutex(0)
    let keeping = Self.keeping(
      { kept.withLock { $0 } },
      save: { data throws(LinkError) in
        writes.withLock { $0 += 1 }
        guard !refusing.withLock({ $0 }) else {
          throw .pairedMacsUnsaved
        }
        kept.withLock { $0 = data }
      }
    )
    let store = PairedMacsStore(keeping: keeping, seal: seal, file: file)
    try await store.remember(work)
    let before = kept.withLock { $0 }
    try PairedMacs([work, home])
      .save(to: .unsaved(), copyingTo: ListFile(file), seal: seal, after: seal.latest ?? 0)
    let read = try #require(seal.latest)
    refusing.withLock { $0 = true }
    #expect(await store.macs == [work, home])
    #expect(writes.withLock { $0 } == 2)
    #expect(kept.withLock { $0 } == before)
    refusing.withLock { $0 = false }
    #expect(await store.confirmed(home.key) == home)
    #expect(writes.withLock { $0 } == 3)
    let latest = try #require(seal.latest)
    #expect(latest > read)
    let healed = ListReading.trusted(PairedMacs([work, home]), serial: latest)
    #expect(ListReading(sealed: try #require(kept.withLock { $0 }), seal: seal, latest: latest) == healed)
    let copy = ListFile(file)
    #expect(copy.read(seal: seal, latest: latest) == healed)
  }

  @Test("a list found behind as it is read again lets its Macs in before the copy behind is saved again, or refused")
  func allowedBeforeRepair() async throws {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: folder) }
    let file = folder.appending(path: "paired-macs.json")
    let kept = Mutex<Data?>(nil)
    let refusing = Mutex(false)
    let watched = Mutex<PairedMacsStore?>(nil)
    let allowed = Mutex<[[String]]>([])
    let macs = [work, home, studio]
    let keeping = Self.keeping(
      { kept.withLock { $0 } },
      save: { data throws(LinkError) in
        if let store = watched.withLock({ $0 }) {
          let names = macs.filter { store.allowedHere.contains($0.key) }
            .map(\.name)
          allowed.withLock { $0.append(names) }
        }
        guard !refusing.withLock({ $0 }) else {
          throw .pairedMacsUnsaved
        }
        kept.withLock { $0 = data }
      }
    )
    let store = PairedMacsStore(keeping: keeping, seal: seal, file: file)
    try await store.remember(work)
    watched.withLock { $0 = store }
    try PairedMacs([work, home])
      .save(to: .unsaved(), copyingTo: ListFile(file), seal: seal, after: seal.latest ?? 0)
    refusing.withLock { $0 = true }
    #expect(await store.macs == [work, home])
    #expect(allowed.withLock { $0 } == [["work", "home"]])
    refusing.withLock { $0 = false }
    try PairedMacs([work, home, studio])
      .save(to: .unsaved(), copyingTo: ListFile(file), seal: seal, after: seal.latest ?? 0)
    #expect(await store.macs == [work, home, studio])
    #expect(allowed.withLock { $0 } == [["work", "home"], ["work", "home", "studio"]])
  }

  @Test("a copy found behind at launch is saved again to both while the lock is held, and left as it is when it isn't")
  func behindAtLaunch() async throws {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: folder) }
    let file = folder.appending(path: "paired-macs.json")
    let lock = folder.appending(path: "paired-macs.lock")
    let kept = Mutex<Data?>(nil)
    let keeping = Self.keeping({ kept.withLock { $0 } }, save: { data in kept.withLock { $0 = data } })
    try await PairedMacsStore(keeping: keeping, seal: seal, file: file)
      .remember(work)
    try PairedMacs([work, home])
      .save(to: .unsaved(), copyingTo: ListFile(file), seal: seal, after: seal.latest ?? 0)
    let before = kept.withLock { $0 }
    let holder = try FileHandle(forUpdating: try Self.touch(lock))
    defer { try? holder.close() }
    #expect(flock(holder.fileDescriptor, LOCK_EX) == 0)
    let unheld = PairedMacsStore(keeping: keeping, seal: seal, file: file, lock: ListLock(lock))
    #expect(unheld.loss == nil)
    #expect(kept.withLock { $0 } == before)
    #expect(flock(holder.fileDescriptor, LOCK_UN) == 0)
    let held = PairedMacsStore(keeping: keeping, seal: seal, file: file, lock: ListLock(lock))
    #expect(held.loss == nil)
    #expect(kept.withLock { $0 } != before)
    #expect(await PairedMacsStore(keeping: keeping, seal: seal).macs == [work, home])
  }

  // Makes an empty file at `url`, with its folder.
  private static func touch(_ url: URL) throws -> URL {
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    #expect(FileManager.default.createFile(atPath: url.path, contents: nil))
    return url
  }
}
