#if os(macOS)
  import EchoLink
  import Foundation
  import Testing

  extension ArrivalFolderTests {
    @Test("clearing a session's arrivals throws away stale kept transfers even when the arrivals can't all be removed")
    func prunesWhenArrivalsStay() throws {
      let manager = FileManager.default
      let root = manager.temporaryDirectory
        .appending(path: UUID().uuidString, directoryHint: .isDirectory)
      let visit = root.appending(path: "visit", directoryHint: .isDirectory)
      let locked = visit.appending(path: "locked.txt")
      let kept = root.appending(path: "Kept", directoryHint: .isDirectory)
      let stale = kept.appending(path: "2026-11-01 at 10.31.05", directoryHint: .isDirectory)
      defer {
        try? manager.setAttributes([.immutable: false], ofItemAtPath: locked.path(percentEncoded: false))
        try? manager.removeItem(at: root)
      }
      try manager.createDirectory(at: visit, withIntermediateDirectories: true)
      try manager.createDirectory(at: stale, withIntermediateDirectories: true)
      try manager.setAttributes(
        [.creationDate: Date(timeIntervalSince1970: 1_000_000)],
        ofItemAtPath: stale.path(percentEncoded: false)
      )
      try Data("a".utf8)
        .write(to: locked)
      try manager.setAttributes([.immutable: true], ofItemAtPath: locked.path(percentEncoded: false))
      ArrivalFolder.disk(at: visit, keeping: kept)
        .clear()
      #expect(manager.fileExists(atPath: locked.path(percentEncoded: false)))
      #expect(!manager.fileExists(atPath: stale.path(percentEncoded: false)))
    }
  }
#endif
