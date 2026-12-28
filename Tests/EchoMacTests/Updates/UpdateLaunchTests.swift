import EchoFront
import EchoFrontTestSupport
import EchoHost
import Foundation
import Testing

@testable import EchoMac

@MainActor
struct UpdateLaunchTests {
  private func configuration(_ staged: StagedUpdate, launching id: UUID?) throws -> Configuration {
    var configuration = Configuration.fixture(source: try UpdateSource.fixture(), at: staged.installed)
    configuration.updateLaunchID = id
    return configuration
  }

  @Test("the copy opened for the install under way registers, then confirms")
  func thisInstall() async throws {
    try await InstallFixture.withInstall { staged in
      let transaction = try UpdateTransaction.begin(staged, sharing: nil)
      try transaction.exchange()
      guard
        case .handingOver(let handoff) = UpdateLaunch.register(try configuration(staged, launching: transaction.id))
      else {
        Issue.record("The new copy didn't register")
        return
      }
      #expect(await UpdateLaunch.confirm(handoff.handshake) { _ in true })
      #expect(transaction.handshake.isReady(getpid()))
    }
  }

  @Test("a new copy that lost the choice to share the old copy had never says it is ready, so the old one takes over")
  func notSharingAsChosen() async throws {
    try await InstallFixture.withInstall { staged in
      let transaction = try UpdateTransaction.begin(staged, sharing: HandoffSharing(chosen: true, serving: true))
      try transaction.exchange()
      guard
        case .handingOver(let handoff) = UpdateLaunch.register(try configuration(staged, launching: transaction.id))
      else {
        Issue.record("The new copy didn't register")
        return
      }
      let missing = FileManager.default.temporaryDirectory
        .appending(path: UUID().uuidString)
        .appendingPathExtension("plist")
      let echo = EchoController.keyless(Preferences(PreferenceStore.inMemory(), saved: missing))
      #expect(await !UpdateLaunch.confirm(handoff.handshake, takesOver: echo.takesOver) { _ in })
      #expect(!transaction.handshake.isReady(getpid()))
    }
  }

  @Test(
    "a new copy taking over from one that shared says it is ready only once its own sharing listens",
    .timeLimit(.minutes(1))
  )
  func readyOnceListening() async throws {
    try await InstallFixture.withInstall { staged in
      let transaction = try UpdateTransaction.begin(staged, sharing: HandoffSharing(chosen: true, serving: true))
      try transaction.exchange()
      guard
        case .handingOver(let handoff) = UpdateLaunch.register(try configuration(staged, launching: transaction.id))
      else {
        Issue.record("The new copy didn't register")
        return
      }
      let preferences = Preferences(PreferenceStore.inMemory())
      preferences.shareThisMac = true
      let echo = EchoController.keyless(preferences)
      let pauses = HeldPauses()
      defer { pauses.cancelAll() }
      // Unstructured: the confirmation waits on the listener while the test opens it.
      let confirming = Task {
        await UpdateLaunch.confirm(handoff.handshake, takesOver: echo.takesOver) { try await pauses.pause($0) }
      }
      await pauses.asked(for: UpdateLaunch.listenLimit)
      #expect(!transaction.handshake.isReady(getpid()))
      var listening = HostState()
      listening.isListening = true
      await echo.heard(listening)
      #expect(await confirming.value)
      #expect(transaction.handshake.isReady(getpid()))
    }
  }

  @Test("a copy opened for an install whose journal can't be read quits, never starting as any copy beside it")
  func unreadableJournal() async throws {
    try await InstallFixture.withInstall { staged in
      let transaction = try UpdateTransaction.begin(staged, sharing: nil)
      try transaction.exchange()
      try Data("{".utf8)
        .write(to: transaction.folder.appending(path: UpdateFiles.journal))
      guard case .quit = UpdateLaunch.register(try configuration(staged, launching: transaction.id)) else {
        Issue.record("The new copy didn't quit")
        return
      }
    }
  }

  @Test("a copy macOS reopens at login with an update's identifier starts as any copy and records nothing")
  func reopenedAtLogin() async throws {
    try await InstallFixture.withInstall { staged in
      guard case .ordinary = UpdateLaunch.register(try configuration(staged, launching: UUID())) else {
        Issue.record("A copy with a finished update's identifier didn't start")
        return
      }
      // The new copy took over, and the old one ended before it retired the install.
      let transaction = try UpdateTransaction.begin(staged, sharing: nil)
      try transaction.exchange()
      try transaction.handshake.register(pid: 42)
      try transaction.handshake.confirm(pid: 42)
      guard case .ordinary = UpdateLaunch.register(try configuration(staged, launching: transaction.id)) else {
        Issue.record("A copy reopened at login didn't start")
        return
      }
      #expect(transaction.handshake.launchingPID == 42)
      #expect(transaction.handshake.isReady(42))
    }
  }

  @Test("a launch that finds Echo's folder held by another install starts, leaving the install to whoever holds it")
  func recoveryWhileBusy() async throws {
    try await InstallFixture.withInstall { staged in
      let transaction = try UpdateTransaction.begin(staged, sharing: nil)
      try transaction.exchange()
      let lock = try FolderLock(for: staged.installed)
      defer { lock.release() }
      #expect(await UpdateLaunch.recover(try configuration(staged, launching: nil)) == .start(nil))
      #expect(try InstallFixture.build(at: staged.installed) == "11")
    }
  }

  @Test("a build that names no signature can't trust either copy of an unfinished update")
  func unsigned() async throws {
    try await InstallFixture.withInstall { staged in
      _ = try UpdateTransaction.begin(staged, sharing: nil)
      var configuration = try configuration(staged, launching: nil)
      configuration.updateSource = nil
      #expect(await UpdateLaunch.recover(configuration) == .start(.restore))
    }
  }
}
