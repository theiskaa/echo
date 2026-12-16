import EchoTestSupport
import Foundation
import Testing

@testable import EchoApp

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct HandoffSharingTests {
  @Test("the person's choice to share is said to the new copy as the install commits, before it opens")
  func saidBeforeLaunch() async throws {
    try await InstallFixture.withInstall { staged in
      let transaction = try UpdateTransaction.begin(staged)
      var said: Bool?
      try await HandoffSharing { true }
        .launch(transaction) { transaction throws(UpdateFailure) in
          said = transaction.handshake.expectedSharing
        }
      #expect(said == true)
      #expect(transaction.handshake.acceptsLaunch)
    }
  }

  @Test("the person changing sharing while the new copy opens withdraws its launch")
  func changeWithdraws() async throws {
    try await InstallFixture.withInstall { staged in
      let transaction = try UpdateTransaction.begin(staged)
      let sessions = FakeSessions()
      sessions.sharing = true
      let sharing = HandoffSharing { sessions.sharing }
      let (opens, open) = AsyncStream<Void>.makeStream()
      // Unstructured: the launch waits for the copy to open while the test changes sharing under it.
      let launching = Task {
        try await sharing.launch(transaction) { _ throws(UpdateFailure) in
          for await _ in opens {}
        }
      }
      await eventually { transaction.handshake.expectedSharing == true }
      sessions.sharing = false
      await eventually { !transaction.handshake.acceptsLaunch }
      open.finish()
      try await launching.value
    }
  }

  @Test("the person changing sharing once the new copy opened withdraws nothing, and before the install is theirs")
  func changeAfterOpening() async throws {
    try await InstallFixture.withInstall { staged in
      let sessions = FakeSessions()
      let sharing = HandoffSharing { sessions.sharing }
      sessions.sharing = true
      sessions.sharing = false
      let transaction = try UpdateTransaction.begin(staged)
      try await sharing.launch(transaction) { _ throws(UpdateFailure) in }
      #expect(transaction.handshake.expectedSharing == false)
      sessions.sharing = true
      #expect(transaction.handshake.acceptsLaunch)
    }
  }
}
