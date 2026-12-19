import CryptoKit
import EchoFront
import EchoFrontTestSupport
import EchoHost
import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoMac

@MainActor
@Suite(.serialized)
final class UpdateControllerTests {
  private typealias Prepare = () async throws(UpdateFailure) -> StagedUpdate
  private typealias Install =
    (StagedUpdate, UpdateRelease, UpdateSource, () -> HandoffSharing) async throws(UpdateFailure) -> Void

  private let release = UpdateRelease.fixture()
  // A fixed moment: the controller reads the time only through its clock.
  private let morning = Date(timeIntervalSinceReferenceDate: 1_000_000)
  private let choices = PreferenceStore.inMemory()

  private func staged() throws -> StagedUpdate {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
    let app = folder.appending(path: "Echo.app")
    return StagedUpdate(folder: folder, candidate: app, installed: app, previousBuild: "1")
  }

  // A controller over `sessions` whose feed offers `release`, newer than its build, unless `check` says otherwise.
  private func controller(
    _ sessions: FakeSessions,
    preferences: Preferences? = nil,
    check: ((UpdateSource) async throws(UpdateFailure) -> UpdateRelease)? = nil,
    prepare: @escaping Prepare = { throw .invalid },
    install: @escaping Install = { _, _, _, _ in },
    othersGone: @escaping () async -> Void = {},
    recover: @escaping () async throws(UpdateFailure) -> Bool = { true },
    quit: @escaping () -> Void = {},
    clock: AppClock? = nil,
    warning: @escaping (UpdateRelease) -> String? = { _ in nil },
    offered: @escaping () -> Void = {}
  ) throws -> UpdateController {
    let morning = morning
    let release = release
    return UpdateController(
      configuration: .fixture(source: try UpdateSource.fixture()),
      preferences: try preferences ?? self.preferences(),
      gate: sessions.gate,
      steps: UpdateSteps(
        check: check ?? { _ in release },
        prepare: { _, _, _ throws(UpdateFailure) in try await prepare() },
        install: install,
        othersGone: othersGone,
        recover: recover
      ),
      quit: quit,
      clock: clock ?? AppClock(now: { morning }, pause: { _ in }),
      warning: warning,
      offered: offered
    )
  }

  private func preferences() throws -> Preferences {
    Preferences(choices)
  }

  // Checks, and clicks Update on the newer version offered.
  private func update(_ card: UpdateController) async {
    card.check()
    await eventually { card.phase == .available(release) }
    card.primary()
  }

  @Test("checking again after dismissing a failed restore brings back the reinstall instruction")
  func checkAfterFailedRestore() throws {
    let card = try controller(FakeSessions())
    card.recoveryFailed(.restore)
    card.dismiss()
    card.checkWhenOpened()
    #expect(card.phase == .idle)
    card.check()
    #expect(card.phase == .failed(.restore, nil))
  }

  @Test(
    "dismissing while Echo closes for an update leaves it open, closed or not, discards the staged copy and no card",
    arguments: [IdleAnswer.closed, .retry(after: .seconds(7))]
  )
  func dismissWhileClosing(answer: IdleAnswer) async throws {
    let staged = try staged()
    let sessions = FakeSessions()
    sessions.answer = answer
    let (entered, enter) = AsyncStream<Void>.makeStream()
    let (closes, close) = AsyncStream<Void>.makeStream()
    sessions.closing = {
      enter.finish()
      for await _ in closes {}
    }
    let card = try controller(sessions, prepare: { staged })
    await update(card)
    for await _ in entered {}
    card.dismiss()
    close.finish()
    await eventually { !FileManager.default.fileExists(atPath: staged.folder.path) }
    // Closing that didn't close opened Echo again itself.
    #expect(sessions.resumes == (answer == .closed ? 1 : 0))
    #expect(card.phase == .idle)
  }

  @Test("quitting waits for a cancelled preparation to release its files")
  func quitDuringPreparation() async throws {
    let staged = try staged()
    let sessions = FakeSessions()
    let (entered, signal) = AsyncStream<Void>.makeStream()
    var preparation: CheckedContinuation<Void, Never>?
    let card = try controller(
      sessions,
      prepare: {
        await withCheckedContinuation {
          preparation = $0
          signal.finish()
        }
        return staged
      }
    )
    await update(card)
    for await _ in entered {}
    let cleanup = try #require(card.prepareToQuit())
    #expect(card.phase == .idle)
    preparation?.resume()
    await cleanup.value
    #expect(sessions.closes == 0)
    #expect(!FileManager.default.fileExists(atPath: staged.folder.path))
  }

  @Test("an install that can't put the previous Echo back still gives the Mac back")
  func failedRestoreResumes() async throws {
    let sessions = FakeSessions()
    let staged = try staged()
    let card = try controller(
      sessions,
      prepare: { staged },
      install: { _, _, _, _ throws(UpdateFailure) in throw .restore }
    )
    await update(card)
    await eventually { card.phase == .failed(.restore, release) }
    #expect(sessions.resumes == 1)
  }

  @Test("an earlier install's folder left beside Echo neither keeps Echo closed nor stops a later check")
  func unfinishedDoesNotBlock() async throws {
    let sessions = FakeSessions()
    let staged = try staged()
    let card = try controller(
      sessions,
      prepare: { staged },
      install: { _, _, _, _ throws(UpdateFailure) in throw .unfinished }
    )
    await update(card)
    await eventually { card.phase == .failed(.unfinished, release) }
    #expect(sessions.resumes == 1)
    card.check()
    #expect(card.phase == .checking)
  }

  @Test("an install that fails while Echo quits doesn't give the Mac back: quitting ends sharing for good")
  func noResumeWhileQuitting() async throws {
    let sessions = FakeSessions()
    let (installing, started) = AsyncStream<Void>.makeStream()
    let (failing, fail) = AsyncStream<Void>.makeStream()
    let staged = try staged()
    let card = try controller(
      sessions,
      prepare: { staged },
      install: { _, _, _, _ throws(UpdateFailure) in
        started.finish()
        for await _ in failing {}
        throw .launch
      }
    )
    await update(card)
    for await _ in installing {}
    let cleanup = card.prepareToQuit()
    fail.finish()
    await cleanup?.value
    #expect(sessions.resumes == 0)
  }

  @Test("a new copy that couldn't be stopped keeps its card and Echo closed until it is gone, then Echo is put back")
  func unstoppedSettles() async throws {
    let sessions = FakeSessions()
    let (gone, goes) = AsyncStream<Void>.makeStream()
    var recovered = 0
    let staged = try staged()
    let card = try controller(
      sessions,
      prepare: { staged },
      install: { _, _, _, _ throws(UpdateFailure) in throw .unstopped },
      othersGone: { for await _ in gone {} },
      recover: {
        recovered += 1
        return true
      }
    )
    await update(card)
    await eventually { card.phase == .failed(.unstopped, release) }
    card.dismiss()
    card.check()
    #expect(card.phase == .failed(.unstopped, release))
    #expect(sessions.resumes == 0)
    goes.finish()
    await eventually { sessions.resumes == 1 }
    #expect(recovered == 1)
    #expect(card.phase == .failed(.launch, release))
  }

  @Test("a new copy gone while another install holds Echo's folder leaves the install to the next launch, Echo open")
  func unstoppedWhileBusy() async throws {
    let sessions = FakeSessions()
    let staged = try staged()
    let card = try controller(
      sessions,
      prepare: { staged },
      install: { _, _, _, _ throws(UpdateFailure) in throw .unstopped },
      recover: { () throws(UpdateFailure) in throw .busy }
    )
    await update(card)
    await eventually { card.phase == .failed(.unfinished, release) }
    #expect(sessions.resumes == 1)
  }

  @Test("an update waits for every session to end and the person to be here, then installs and quits")
  func waitsThenInstalls() async throws {
    let sessions = FakeSessions()
    sessions.idle = false
    var installed = 0
    var quits = 0
    let staged = try staged()
    let card = try controller(
      sessions,
      prepare: { staged },
      install: { _, _, _, _ in installed += 1 },
      quit: { quits += 1 }
    )
    await update(card)
    await eventually { card.phase == .waiting(.sessions) }
    #expect(sessions.closes == 0)
    sessions.idle = true
    await eventually { quits == 1 }
    #expect(sessions.closes == 1)
    #expect(installed == 1)
    #expect(card.handedOff)
  }

  @Test("an install hands over sharing through the gate as it commits, never while the update only waits")
  func handsOverSharing() async throws {
    let sessions = FakeSessions()
    sessions.sharing = true
    sessions.idle = false
    var handed: [HandoffSharing] = []
    let staged = try staged()
    let card = try controller(
      sessions,
      prepare: { staged },
      install: { _, _, _, handOver in handed.append(handOver()) }
    )
    await update(card)
    await eventually { card.phase == .waiting(.sessions) }
    #expect(sessions.handedOver.isEmpty)
    sessions.idle = true
    await eventually { card.handedOff }
    #expect(handed == [HandoffSharing(chosen: true, serving: true)])
    #expect(sessions.handedOver == handed)
  }

  @Test("an update sharing isn't ready for waits as long as sharing says, then asks again")
  func asksAgainWhenSharingSays() async throws {
    let sessions = FakeSessions()
    sessions.answer = .retry(after: .seconds(7))
    let pauses = HeldPauses()
    let clock = AppClock(now: { Date(timeIntervalSinceReferenceDate: 1_000_000) }, pause: pauses.pause)
    var installed = 0
    let staged = try staged()
    let card = try controller(sessions, prepare: { staged }, install: { _, _, _, _ in installed += 1 }, clock: clock)
    await update(card)
    await eventually { pauses.holding(.seconds(7)) == 1 }
    // No session runs: sharing waits for something else, such as a viewer that may still come back.
    #expect(card.phase == .waiting(.sharing))
    sessions.answer = .closed
    pauses.end(.seconds(7))
    await eventually { installed == 1 }
    #expect(sessions.closes == 2)
    card.dismiss()
    pauses.cancelAll()
  }

  @Test("an update never installs while the person is away from an unshared Mac, even if they leave as it closes")
  func waitsForThePerson() async throws {
    let sessions = FakeSessions()
    sessions.present = false
    sessions.closing = { sessions.present = false }
    var installed = 0
    let staged = try staged()
    let card = try controller(sessions, prepare: { staged }, install: { _, _, _, _ in installed += 1 })
    await update(card)
    await eventually { card.phase == .waiting(.person) }
    #expect(sessions.closes == 0)
    sessions.present = true
    await eventually { sessions.resumes == 1 }
    #expect(installed == 0)
    #expect(card.phase == .waiting(.person))
    sessions.closing = {}
    sessions.present = true
    await eventually { installed == 1 }
  }

  @Test("on a shared Mac nobody has touched for a while, a downloaded update installs with nobody at it, then quits")
  func installsAlone() async throws {
    let sessions = FakeSessions()
    sessions.present = false
    sessions.sharing = true
    sessions.untouched = SelfUpdateRule.untouched
    var installed = 0
    var quits = 0
    let staged = try staged()
    let card = try controller(
      sessions,
      prepare: { staged },
      install: { _, _, _, _ in installed += 1 },
      quit: { quits += 1 }
    )
    await update(card)
    await eventually { quits == 1 }
    #expect(installed == 1)
    #expect(sessions.closes == 1)
    #expect(sessions.resumes == 0)
  }

  @Test("a shared Mac touched a while ago waits out the rest before it installs with nobody at it")
  func waitsOutTheRest() async throws {
    let sessions = FakeSessions()
    sessions.present = false
    sessions.sharing = true
    sessions.untouched = SelfUpdateRule.untouched - .seconds(60)
    let pauses = HeldPauses()
    let clock = AppClock(now: { Date(timeIntervalSinceReferenceDate: 1_000_000) }, pause: pauses.pause)
    var installed = 0
    let staged = try staged()
    let card = try controller(sessions, prepare: { staged }, install: { _, _, _, _ in installed += 1 }, clock: clock)
    await update(card)
    await eventually { pauses.holding(.seconds(60)) == 1 }
    #expect(card.phase == .waiting(.unused))
    #expect(sessions.closes == 0)
    sessions.untouched = SelfUpdateRule.untouched
    pauses.end(.seconds(60))
    await eventually { installed == 1 }
    card.dismiss()
    pauses.cancelAll()
  }

  @Test("the person back at a shared Mac mid-wait installs at once, the rest of the wait called off, the clock unmoved")
  func backMidWait() async throws {
    let sessions = FakeSessions()
    sessions.present = false
    sessions.sharing = true
    sessions.untouched = SelfUpdateRule.untouched - .seconds(60)
    let pauses = HeldPauses()
    let clock = AppClock(now: { Date(timeIntervalSinceReferenceDate: 1_000_000) }, pause: pauses.pause)
    var installed = 0
    let staged = try staged()
    let card = try controller(sessions, prepare: { staged }, install: { _, _, _, _ in installed += 1 }, clock: clock)
    await update(card)
    await eventually { pauses.holding(.seconds(60)) == 1 }
    sessions.present = true
    await eventually { installed == 1 }
    #expect(pauses.holding(.seconds(60)) == 0)
    card.dismiss()
    pauses.cancelAll()
  }

  @Test("sharing turned off mid-wait calls the wait off, and the update waits for the person instead")
  func sharingOffMidWait() async throws {
    let sessions = FakeSessions()
    sessions.present = false
    sessions.sharing = true
    sessions.untouched = SelfUpdateRule.untouched - .seconds(60)
    let pauses = HeldPauses()
    let clock = AppClock(now: { Date(timeIntervalSinceReferenceDate: 1_000_000) }, pause: pauses.pause)
    var installed = 0
    let staged = try staged()
    let card = try controller(sessions, prepare: { staged }, install: { _, _, _, _ in installed += 1 }, clock: clock)
    await update(card)
    await eventually { pauses.holding(.seconds(60)) == 1 }
    sessions.sharing = false
    sessions.untouched = SelfUpdateRule.untouched
    await eventually { pauses.holding(.seconds(60)) == 0 }
    await eventually { card.phase == .waiting(.person) }
    #expect(sessions.closes == 0)
    #expect(installed == 0)
    sessions.present = true
    await eventually { installed == 1 }
    card.dismiss()
    pauses.cancelAll()
  }

  @Test("sharing turned off while Echo closes for an update alone gives the Mac back, and nothing installs")
  func sharingOffWhileClosing() async throws {
    let sessions = FakeSessions()
    sessions.present = false
    sessions.sharing = true
    sessions.untouched = SelfUpdateRule.untouched
    sessions.closing = { sessions.sharing = false }
    var installed = 0
    let staged = try staged()
    let card = try controller(sessions, prepare: { staged }, install: { _, _, _, _ in installed += 1 })
    await update(card)
    await eventually { sessions.resumes == 1 }
    #expect(installed == 0)
    #expect(sessions.closes == 1)
    card.dismiss()
  }

  @Test("with automatic updates off, a shared Mac waits for the person, and turning them on installs at once")
  func automaticOff() async throws {
    let sessions = FakeSessions()
    sessions.present = false
    sessions.sharing = true
    sessions.untouched = SelfUpdateRule.untouched
    let preferences = try preferences()
    preferences.checksForUpdates = false
    var installed = 0
    let staged = try staged()
    let card = try controller(
      sessions,
      preferences: preferences,
      prepare: { staged },
      install: { _, _, _, _ in installed += 1 }
    )
    await update(card)
    await eventually { card.phase == .waiting(.person) }
    #expect(sessions.closes == 0)
    preferences.checksForUpdates = true
    await eventually { installed == 1 }
  }

  @Test("someone using a shared Mac as Echo closes for an update alone gives it back, and it waits again")
  func touchedWhileClosing() async throws {
    let sessions = FakeSessions()
    sessions.present = false
    sessions.sharing = true
    sessions.untouched = SelfUpdateRule.untouched
    sessions.closing = { sessions.untouched = .zero }
    let (steps, step) = AsyncStream<Void>.makeStream()
    let clock = AppClock(
      now: { Date(timeIntervalSinceReferenceDate: 1_000_000) },
      pause: { _ in
        for await _ in steps { return }
      }
    )
    var installed = 0
    let staged = try staged()
    let card = try controller(sessions, prepare: { staged }, install: { _, _, _, _ in installed += 1 }, clock: clock)
    await update(card)
    await eventually { sessions.resumes == 1 }
    #expect(installed == 0)
    #expect(card.phase == .waiting(.unused))
    card.dismiss()
    step.finish()
  }

  @Test("a signed release that speaks a newer wire warns on its card that a Mac opened from here needs it too")
  func warnsOfMacsBehind() async throws {
    let signed = try Self.newerWire()
    let studio = PairedMac(
      name: "Studio",
      address: "Studio.local",
      key: KeyHash.sample("Studio"),
      mayConnectHere: false
    )
    let preferences = try preferences()
    preferences.shared.opened(studio.choiceID, at: morning)
    let card = try controller(
      FakeSessions(),
      preferences: preferences,
      check: { _ in signed },
      warning: UpdateController.warning(paired: { [studio] }, preferences: preferences)
    )
    card.check()
    await eventually { card.phase == .available(signed) }
    let warning = UpdateWarningWords.named(["Studio"])
    #expect(card.warning == warning)
    let shown = UpdatePresenter.card(card.phase, warning: card.warning)
    #expect(shown?.detail == UpdateWords.reopensAfter(warning: warning))
  }

  @Test("a newer wire offered before the paired Macs are read warns that they may need it, then names those behind")
  func warnsBeforeListRead() async throws {
    let signed = try Self.newerWire()
    let readable = Mutex(false)
    let store = PairedMacsStore(keeping: .unsaved(), seal: TestSeal.make { readable.withLock { $0 } })
    let studio = PairedMac(
      name: "Studio",
      address: "Studio.local",
      key: KeyHash.sample("Studio"),
      mayConnectHere: false
    )
    let preferences = try preferences()
    preferences.shared.opened(studio.choiceID, at: morning)
    let echo = EchoController.keyed(store, preferences: preferences)
    let card = try controller(
      FakeSessions(),
      preferences: preferences,
      check: { _ in signed },
      warning: UpdateController.warning(paired: { echo.knownMacs }, preferences: preferences)
    )
    card.check()
    await eventually { card.phase == .available(signed) }
    #expect(card.warning == UpdateWarningWords.pairedMay)
    readable.withLock { $0 = true }
    try await store.remember(studio)
    await echo.refreshMacs()
    #expect(card.warning == UpdateWarningWords.named(["Studio"]))
  }

  @Test("a newer wire offered while the paired Macs couldn't be read reads them once more, and names those behind")
  func readsAgainOnOffer() async throws {
    let signed = try Self.newerWire()
    let readable = Mutex(true)
    let store = PairedMacsStore(keeping: .unsaved(), seal: TestSeal.make { readable.withLock { $0 } })
    let studio = PairedMac(
      name: "Studio",
      address: "Studio.local",
      key: KeyHash.sample("Studio"),
      mayConnectHere: false
    )
    try await store.remember(studio)
    readable.withLock { $0 = false }
    let preferences = try preferences()
    preferences.shared.opened(studio.choiceID, at: morning)
    let echo = EchoController.keyed(store, preferences: preferences)
    await echo.refreshMacs()
    #expect(echo.knownMacs == nil)
    readable.withLock { $0 = true }
    let card = try controller(
      FakeSessions(),
      preferences: preferences,
      check: { _ in signed },
      warning: UpdateController.warning(paired: { echo.knownMacs }, preferences: preferences),
      offered: echo.readMacsIfUnknown
    )
    card.check()
    await eventually { card.warning == UpdateWarningWords.named(["Studio"]) }
    #expect(card.warning == UpdateWarningWords.named(["Studio"]))
  }

  // A release, signed, that speaks a newer wire than this build.
  private static func newerWire() throws -> UpdateRelease {
    let key = Curve25519.Signing.PrivateKey()
    let fields: [String: Any] = [
      "schema": 1, "bundleID": "dev.theiskaa.echo", "version": "1.2.0", "build": 2, "minimumMacOS": "26",
      "architectures": ["arm64"], "path": "releases/Echo-1.2.0.dmg", "size": 3,
      "sha256": String(repeating: "f", count: 64), "notes": "Echo for Mac.", "wire": Int(WireVersion.current) + 1,
    ]
    let payload = try JSONSerialization.data(withJSONObject: fields)
    let envelope = try JSONEncoder()
      .encode(["payload": payload, "signature": try key.signature(for: payload)])
    return try UpdateRelease.verified(envelope, key: key.publicKey.rawRepresentation)
  }

  @Test("Retry after another account ran Echo installs the copy it kept, without downloading again")
  func retryKeepsCopy() async throws {
    let sessions = FakeSessions()
    var others = true
    var installs: [URL] = []
    var prepared = 0
    let staged = try staged()
    let card = try controller(
      sessions,
      prepare: {
        prepared += 1
        return staged
      },
      install: { staged, _, _, _ throws(UpdateFailure) in
        installs.append(staged.folder)
        if others { throw .inUse }
      }
    )
    await update(card)
    await eventually { card.phase == .failed(.inUse, release) }
    #expect(FileManager.default.fileExists(atPath: staged.folder.path))
    others = false
    card.primary()
    await eventually { card.handedOff }
    #expect(prepared == 1)
    #expect(installs == [staged.folder, staged.folder])
  }

  @Test("a check asked for while a quiet one runs shows how that one ends, even when it fails")
  func quietThenAsked() async throws {
    let (answers, answer) = AsyncStream<Void>.makeStream()
    var checks = 0
    let card = try controller(
      FakeSessions(),
      check: { _ throws(UpdateFailure) in
        checks += 1
        for await _ in answers {}
        throw .network
      }
    )
    card.checkWhenOpened()
    #expect(card.phase == .quietCheck)
    card.check()
    #expect(card.phase == .checking)
    answer.finish()
    await eventually { card.phase == .failed(.network, nil) }
    #expect(checks == 1)
  }

  @Test("opening the window doesn't check by itself once the person turned that off")
  func checksOnlyWhenOn() throws {
    let preferences = try preferences()
    preferences.checksForUpdates = false
    let card = try controller(FakeSessions(), preferences: preferences)
    card.checkWhenOpened()
    #expect(card.phase == .idle)
    #expect(preferences.lastUpdateCheck == nil)
  }

  @Test("a check made by opening the window shows nothing unless a newer version is out")
  func quietCheckIsQuiet() async throws {
    let card = try controller(FakeSessions()) { _ throws(UpdateFailure) in throw .network }
    card.checkWhenOpened()
    #expect(card.phase == .quietCheck)
    await eventually { card.phase == .idle }
  }
}
