import Foundation
import Testing

@testable import EchoMac

struct UpdateRecoveryTests {
  @Test("a crash before the swap leaves the installed version in place")
  func interruptedBeforeSwap() async throws {
    try await InstallFixture.withInstall { staged in
      _ = try UpdateTransaction.begin(staged, sharing: nil)
      #expect(try await !UpdateRecovery.recover(at: staged.installed, keep: { _ in }, verify: { _ in true }))
      #expect(try InstallFixture.build(at: staged.installed) == "10")
      #expect(!FileManager.default.fileExists(atPath: UpdateFiles.pending(for: staged.installed).path))
    }
  }

  @Test("a fresh launch restores an interrupted swap exactly once")
  func interruptedAfterSwap() async throws {
    try await InstallFixture.withInstall { staged in
      let transaction = try UpdateTransaction.begin(staged, sharing: nil)
      try transaction.exchange()
      #expect(try await UpdateRecovery.recover(at: staged.installed, keep: { _ in }, verify: { _ in true }))
      #expect(try InstallFixture.build(at: staged.installed) == "10")
      #expect(try await !UpdateRecovery.recover(at: staged.installed, keep: { _ in }, verify: { _ in true }))
    }
  }

  @Test(
    "a manual reinstall, whoever signed it, supersedes an interrupted update, both copies kept, and can update again"
  )
  func reinstalledAfterSwap() async throws {
    try await InstallFixture.withInstall { staged in
      let manager = FileManager.default
      let transaction = try UpdateTransaction.begin(staged, sharing: nil)
      try transaction.exchange()
      let displaced = staged.installed.deletingLastPathComponent()
        .appending(path: "Displaced.app")
      try manager.moveItem(at: staged.installed, to: displaced)
      try manager.copyItem(at: displaced, to: staged.installed)
      try manager.moveItem(at: transaction.backup, to: transaction.folder.appending(path: "Original.app"))
      try manager.copyItem(at: displaced, to: transaction.backup)
      #expect(try await !UpdateRecovery.recover(at: staged.installed, keep: { _ in }, verify: { _ in false }))
      #expect(try InstallFixture.build(at: staged.installed) == "11")
      #expect(try InstallFixture.build(at: InstallFixture.preservedBackup(beside: staged.installed)) == "11")
      try manager.createDirectory(
        at: staged.folder,
        withIntermediateDirectories: false,
        attributes: [.posixPermissions: 0o700]
      )
      try manager.copyItem(at: staged.installed, to: staged.candidate)
      _ = try UpdateTransaction.begin(staged, sharing: nil)
    }
  }

  @Test("the replacement leaves a live installer's rollback copy alone")
  func installerOwnsRecovery() async throws {
    try await InstallFixture.withInstall { staged in
      let lock = try FolderLock(for: staged.installed)
      defer { lock.release() }
      let transaction = try UpdateTransaction.begin(staged, sharing: nil)
      try transaction.exchange()
      await #expect(throws: UpdateFailure.busy) {
        try await UpdateRecovery.recover(at: staged.installed, keep: { _ in }, verify: { _ in true })
      }
      #expect(try InstallFixture.build(at: transaction.backup) == "10")
    }
  }

  @Test(
    "an unidentified backup is kept beside whatever Echo is installed, and an update can begin again",
    arguments: [false, true]
  )
  func damagedJournal(hasRecord: Bool) async throws {
    try await InstallFixture.withInstall { staged in
      let manager = FileManager.default
      let pending = UpdateFiles.pending(for: staged.installed)
      try manager.createDirectory(
        at: pending,
        withIntermediateDirectories: false,
        attributes: [.posixPermissions: 0o700]
      )
      try manager.copyItem(at: staged.candidate, to: pending.appending(path: "Echo.app"))
      if hasRecord {
        try Data("{".utf8)
          .write(to: pending.appending(path: "transaction.json"))
      }
      let longAgo = Date(timeIntervalSinceNow: -2 * TimeInterval(UpdateLeftovers.setAsideFor.components.seconds))
      try manager.setAttributes([.modificationDate: longAgo], ofItemAtPath: pending.path)
      #expect(try await !UpdateRecovery.recover(at: staged.installed, keep: { _ in }, verify: { _ in false }))
      #expect(try InstallFixture.build(at: staged.installed) == "10")
      // Set aside just now, however long ago the install broke, so the same launch's sweep keeps it.
      await UpdateLeftovers.sweep(beside: staged.installed)
      #expect(try InstallFixture.build(at: InstallFixture.preservedBackup(beside: staged.installed)) == "11")
      _ = try UpdateTransaction.begin(staged, sharing: nil)
    }
  }

  @Test("recovery leaves a journal with unexpected permissions untouched")
  func untrustedJournal() async throws {
    try await InstallFixture.withInstall { staged in
      let manager = FileManager.default
      let pending = UpdateFiles.pending(for: staged.installed)
      try manager.createDirectory(at: pending, withIntermediateDirectories: false)
      try manager.setAttributes([.posixPermissions: 0o755], ofItemAtPath: pending.path)
      await #expect(throws: UpdateFailure.restore) {
        try await UpdateRecovery.recover(at: staged.installed, keep: { _ in }, verify: { _ in true })
      }
      #expect(manager.fileExists(atPath: pending.path))
    }
  }

  @Test("an install another account began is left as it is, and Echo starts here as usual")
  func anotherAccounts() async throws {
    try await InstallFixture.withInstall { staged in
      let transaction = try UpdateTransaction.begin(staged, sharing: nil)
      let recovered = try await UpdateRecovery.recover(
        at: staged.installed,
        account: geteuid() + 1,
        keep: { _ in },
        verify: { _ in true }
      )
      #expect(!recovered)
      #expect(FileManager.default.fileExists(atPath: transaction.folder.path))
    }
  }

  @Test("recovery undoes an install the old copy never accepted, though its new copy said it was ready")
  func readyNeverAccepted() async throws {
    try await InstallFixture.withInstall { staged in
      let transaction = try UpdateTransaction.begin(staged, sharing: nil)
      try transaction.exchange()
      try transaction.handshake.register(pid: 42)
      try transaction.handshake.confirm(pid: 42)
      #expect(try await UpdateRecovery.recover(at: staged.installed, keep: { _ in }, verify: { _ in true }))
      #expect(try InstallFixture.build(at: staged.installed) == "10")
    }
  }

  @Test("recovery that undoes an install keeps the sharing the old copy chose as it committed, for the copy put back")
  func keepsHandedChoice() async throws {
    try await InstallFixture.withInstall { staged in
      let transaction = try UpdateTransaction.begin(staged, sharing: HandoffSharing(chosen: false, serving: false))
      try transaction.exchange()
      var kept: Bool?
      #expect(try await UpdateRecovery.recover(at: staged.installed, keep: { kept = $0 }, verify: { _ in true }))
      #expect(kept == false)
    }
  }

  @Test("recovery refuses an unverified backup")
  func refusesDifferentCode() async throws {
    try await InstallFixture.withInstall { staged in
      let transaction = try UpdateTransaction.begin(staged, sharing: nil)
      try transaction.exchange()
      await #expect(throws: UpdateFailure.restore) {
        try await UpdateRecovery.recover(at: staged.installed, keep: { _ in }, verify: { $0 == staged.installed })
      }
      #expect(try InstallFixture.build(at: staged.installed) == "11")
      #expect(try InstallFixture.build(at: transaction.backup) == "10")
    }
  }
}
