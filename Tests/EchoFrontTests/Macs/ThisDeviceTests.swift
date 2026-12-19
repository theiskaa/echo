import EchoLink
import EchoTestSupport
import Foundation
import Testing

@testable import EchoFront

/// This device's key and paired Macs, read as each app reads them, with the keychain's part given by the test.
struct ThisDeviceTests {
  private let identity = Identity.sample("home")
  private let work = PairedMac(name: "work", address: "work.local", key: .sample("work"), mayConnectHere: false)

  private func read(file: URL?, keeping: ListKeeping, moved: Bool = false) throws -> ThisDevice {
    try ThisDevice.read(
      name: "home",
      file: file,
      lock: ListLock(nil),
      key: { [identity] _ throws(LinkError) in (identity, moved) },
      keeping: keeping
    )
  }

  @Test("the key the keychain gives is this device's, and whether it was made anew is carried, so Macs pair again")
  func keyMoved() throws {
    let moved = try read(file: nil, keeping: .unsaved(), moved: true)
    #expect(moved.identity.keyHash == identity.keyHash)
    #expect(moved.keyMoved)
    #expect(try !read(file: nil, keeping: .unsaved()).keyMoved)
  }

  @Test("a key the keychain can't give is the launch's failure")
  func keyUnavailable() {
    #expect(throws: LinkError.identityUnavailable) {
      try ThisDevice.read(
        name: "home",
        file: nil,
        lock: ListLock(nil),
        key: { _ throws(LinkError) in throw .identityUnavailable },
        keeping: .unsaved()
      )
    }
  }

  @Test("the paired list is read from the keychain, and from the copy for older builds only where a file is given")
  func listCopies() async throws {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    let file = folder.appending(path: "paired.json")
    let keeping = ListKeeping.unsaved()
    try await read(file: file, keeping: keeping)
      .store
      .remember(work)
    #expect(try await read(file: nil, keeping: keeping).store.macs == [work])
    #expect(try await read(file: file, keeping: .unsaved()).store.macs == [work])
    #expect(try await read(file: nil, keeping: .unsaved()).store.macs.isEmpty)
  }
}
