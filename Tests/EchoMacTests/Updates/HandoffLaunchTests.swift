import AppKit
import EchoTestClock
import EchoTestSupport
import Testing

@testable import EchoMac

@MainActor
struct HandoffLaunchTests {
  // Installs `staged` with every check passing, and `launch` as the launch.
  private func install(
    _ staged: StagedUpdate,
    launch: (UpdateTransaction) async throws(UpdateFailure) -> Void
  ) async throws(UpdateFailure) {
    let checks = HandoffChecks(isRunning: { _ in true }, verify: { _ in }, othersRunning: { _ in false })
    try await UpdateHandoff.install(
      staged,
      checks: checks,
      sharing: { HandoffSharing(chosen: false, serving: false) },
      launch: launch
    )
  }

  @Test("the replacement is opened at the installed path, as a new copy given the install's identifier")
  func opensWithInstall() async throws {
    let signer = try UpdateSource.fixture()
      .signer
    try await InstallFixture.withInstall { staged in
      let transaction = try UpdateTransaction.begin(staged, sharing: nil)
      try await HandoffLaunch.open(staged.installed, transaction: transaction, signer: signer) { url, arguments in
        #expect(url == staged.installed)
        #expect(arguments == [Configuration.updateArgument, transaction.id.uuidString])
        return .current
      } ready: { _ in
        true
      } pause: { duration in
        try await ManualClock.never(duration)
      }
    }
  }

  @Test("the previous Echo put back is opened in this copy's place, so it starts rather than give way to it")
  func opensInPlace() async throws {
    let signer = try UpdateSource.fixture()
      .signer
    try await InstallFixture.withInstall { staged in
      try await HandoffLaunch.open(staged.installed, signer: signer) { _, arguments in
        #expect(arguments == [Configuration.reopenArgument, String(getpid())])
        return .current
      } ready: { _ in
        true
      } pause: { duration in
        try await ManualClock.never(duration)
      }
    }
  }

  @Test("a copy that opens but never says it is ready is withdrawn and the previous Echo put back")
  func neverReady() async throws {
    let signer = try UpdateSource.fixture()
      .signer
    try await InstallFixture.withInstall { staged in
      await #expect(throws: UpdateFailure.launch) {
        try await install(staged) { transaction throws(UpdateFailure) in
          defer { #expect(!transaction.handshake.acceptsLaunch) }
          try await HandoffLaunch.open(staged.installed, transaction: transaction, signer: signer) { _, _ in
            .current
          } ready: { _ in
            false
          } pause: { duration in
            try await ManualClock.never(duration)
          }
        }
      }
      let installed = try InstallFixture.build(at: staged.installed)
      #expect(installed == "10")
    }
  }

  @Test("a new version that doesn't open in time is withdrawn and the previous Echo put back")
  func openTakesTooLong() async throws {
    let signer = try UpdateSource.fixture()
      .signer
    try await InstallFixture.withInstall { staged in
      let (never, opens) = AsyncStream<Void>.makeStream()
      defer { opens.finish() }
      await #expect(throws: UpdateFailure.slowLaunch) {
        try await install(staged) { transaction throws(UpdateFailure) in
          defer { #expect(!transaction.handshake.acceptsLaunch) }
          try await HandoffLaunch.open(staged.installed, transaction: transaction, signer: signer) { _, _ in
            for await _ in never {}
            throw CocoaError(.userCancelled)
          } ready: { _ in
            Issue.record("A launch that never opened has no process to check.")
            return true
          } pause: { _ in
          }
        }
      }
      let installed = try InstallFixture.build(at: staged.installed)
      #expect(installed == "10")
    }
  }

  @Test("declining Open withdraws the launch and puts the previous Echo back")
  func declinedOpen() async throws {
    let signer = try UpdateSource.fixture()
      .signer
    try await InstallFixture.withInstall { staged in
      await #expect(throws: UpdateFailure.launch) {
        try await install(staged) { transaction throws(UpdateFailure) in
          defer { #expect(!transaction.handshake.acceptsLaunch) }
          try await HandoffLaunch.open(staged.installed, transaction: transaction, signer: signer) { _, _ in
            throw CocoaError(.userCancelled)
          } ready: { _ in
            Issue.record("A declined launch has no process to check.")
            return true
          } pause: { duration in
            try await ManualClock.never(duration)
          }
        }
      }
      let installed = try InstallFixture.build(at: staged.installed)
      #expect(installed == "10")
    }
  }
}
