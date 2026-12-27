import EchoFront
import EchoFrontTestSupport
import EchoHost
import EchoLink
import EchoTestSupport
import Foundation
import Synchronization
import Testing

@testable import EchoMac

// Each test keeps its preferences in a domain of its own: one shared by every test let what an earlier test's Echo
// wrote reach the next.
@MainActor
struct EchoControllerTests {
  private let choices = PreferenceStore.inMemory()

  // Echo without this Mac's key: nothing is shared or opened, so only its own state moves.
  private func keyless(_ preferences: Preferences? = nil) throws -> EchoController {
    EchoController.keyless(preferences ?? Preferences(choices))
  }

  // Echo with a key and the paired list `keeping` holds under `seal`.
  private func keyed(_ keeping: ListKeeping, seal: Seal, keyMoved: Bool = false) throws -> EchoController {
    EchoController.keyed(
      PairedMacsStore(keeping: keeping, seal: seal),
      preferences: Preferences(choices),
      keyMoved: keyMoved
    )
  }

  // A seal under which a list was saved, so a place that holds none has lost it.
  private func sealAfterSave() async throws -> Seal {
    let seal = TestSeal.make()
    let work = PairedMac(
      name: "work",
      address: "work",
      key: KeyHash(bytes: Data(repeating: 1, count: 32)),
      mayConnectHere: true
    )
    try await PairedMacsStore(keeping: .unsaved(), seal: seal)
      .remember(work)
    return seal
  }

  @Test("once this Mac keeps too much it says so until Echo quits, after sharing stopped and whatever the person does")
  func fullStays() async throws {
    let echo = try keyless()
    var filled = HostState()
    filled.problem = .overfull
    filled.isFull = true
    await echo.heard(filled)
    await echo.heard(HostState())
    echo.send(.forget(id: "work"))
    #expect(echo.problem == .link(.overfull))
  }

  @Test("a pairing that couldn't be saved is said until the service is over it, and what went wrong since stays said")
  func unsavedPairing() async throws {
    let echo = try keyed(.unsaved(), seal: TestSeal.make())
    var unsaved = HostState()
    unsaved.problem = .pairedMacsUnsaved
    await echo.heard(unsaved)
    #expect(echo.problem == .link(.pairedMacsUnsaved))
    await echo.heard(HostState())
    #expect(echo.problem == nil)
    await echo.heard(unsaved)
    echo.reopenFailed()
    await echo.heard(HostState())
    #expect(echo.problem == .reopenFailed)
  }

  @Test("sharing left on that can't start, as with no key for this Mac, shows the dim glyph until it is turned off")
  func wantedButOff() throws {
    let preferences = Preferences(choices)
    preferences.shareThisMac = true
    let echo = try keyless(preferences)
    #expect(echo.glyph == .notShared)
    echo.send(.share(false))
    #expect(echo.glyph == .idle)
  }

  @Test("a copy without this Mac's key, while sharing is on, doesn't share as chosen; with sharing off it does")
  func keylessSharesAsChosen() throws {
    let preferences = Preferences(choices)
    preferences.shareThisMac = true
    #expect(!(try keyless(preferences)).sharesAsChosen)
    let off = Preferences(PreferenceStore.inMemory())
    #expect(try keyless(off).sharesAsChosen)
  }

  @Test("a copy that couldn't read the person's choices doesn't share as chosen, whatever sharing reads as")
  func unreadSharesNotAsChosen() throws {
    let saved = try PreferencesTests.saved(["shareThisMac": true])
    try Data("not a list".utf8)
      .write(to: saved)
    let preferences = Preferences(PreferenceStore.inMemory(), saved: saved)
    #expect(!preferences.shareThisMac)
    #expect(!(try keyless(preferences)).sharesAsChosen)
  }

  @Test("the paired Macs are unknown until read, and stay so while the list can't be read")
  func knownOnceRead() async throws {
    let readable = Mutex(true)
    let store = PairedMacsStore(keeping: .unsaved(), seal: TestSeal.make { readable.withLock { $0 } })
    let work = PairedMac(name: "work", address: "work", key: KeyHash.sample("work"), mayConnectHere: false)
    try await store.remember(work)
    let echo = EchoController.keyed(store, preferences: Preferences(choices))
    #expect(echo.knownMacs == nil)
    await eventually { echo.knownMacs != nil }
    #expect(echo.knownMacs == [work])
    readable.withLock { $0 = false }
    await echo.refreshMacs()
    #expect(echo.knownMacs == nil)
  }

  @Test("a new copy that found no choices file takes nothing over from a copy whose person shared this Mac")
  func missingFileAfterSharing() throws {
    let outgoing = Preferences(PreferenceStore.inMemory())
    outgoing.shareThisMac = true
    let missing = FileManager.default.temporaryDirectory
      .appending(path: UUID().uuidString)
      .appendingPathExtension("plist")
    let incoming = Preferences(PreferenceStore.inMemory(), saved: missing)
    #expect(!incoming.choicesUnread)
    let echo = try keyless(incoming)
    #expect(!echo.takesOver(.said(HandoffSharing(chosen: outgoing.shareThisMac, serving: true))))
  }

  @Test("a new copy that still reads sharing on takes nothing over from a copy whose person turned it off")
  func staleOnAfterOff() throws {
    let outgoing = Preferences(PreferenceStore.inMemory())
    outgoing.shareThisMac = false
    let incoming = Preferences(PreferenceStore.inMemory())
    incoming.shareThisMac = true
    let echo = try keyless(incoming)
    #expect(!echo.takesOver(.said(HandoffSharing(chosen: outgoing.shareThisMac, serving: false))))
  }

  @Test("a new copy that can't share takes nothing over from one that shared, only from one that couldn't either")
  func keylessAfterSharing() throws {
    let on = Preferences(PreferenceStore.inMemory())
    on.shareThisMac = true
    let echo = try keyless(on)
    #expect(!echo.takesOver(.said(HandoffSharing(chosen: true, serving: true))))
    #expect(echo.takesOver(.said(HandoffSharing(chosen: true, serving: false))))
  }

  @Test("a new copy takes over with the same choice; with no word from an older copy, only if it shares as chosen")
  func sameChoiceTakesOver() throws {
    let off = Preferences(PreferenceStore.inMemory())
    let echoOff = try keyless(off)
    #expect(echoOff.takesOver(.said(HandoffSharing(chosen: false, serving: false))))
    #expect(echoOff.takesOver(.unsaid))
    let on = Preferences(PreferenceStore.inMemory())
    on.shareThisMac = true
    let echoOn = try keyless(on)
    #expect(!echoOn.takesOver(.unsaid))
  }

  @Test("a new copy that can't read what the copy before said of sharing takes nothing over, whatever it chose")
  func unreadableTakesNothing() throws {
    let echo = try keyless(Preferences(PreferenceStore.inMemory()))
    #expect(echo.sharesAsChosen)
    #expect(!echo.takesOver(.unreadable))
  }

  @Test("an install hands over that this copy shared only when sharing was on and ran as Echo closed for it")
  func handsOverServing() async throws {
    let preferences = Preferences(PreferenceStore.inMemory())
    preferences.shareThisMac = true
    let echo = try keyless(preferences)
    echo.sharedAsClosed = true
    #expect(echo.handOver() == HandoffSharing(chosen: true, serving: true))
    #expect(await echo.closeIfIdle() == .closed)
    #expect(echo.handOver() == HandoffSharing(chosen: true, serving: false))
    echo.sharedAsClosed = true
    echo.resumeAfterUpdate()
    echo.send(.share(false))
    #expect(echo.handOver() == HandoffSharing(chosen: false, serving: false))
  }

  @Test("an update waits out a Stop the person made, even once the sharing that held it has gone")
  func updateWaitsOutStop() async throws {
    var gone = Duration.zero
    let echo = EchoController.keyless(Preferences(PreferenceStore.inMemory()), elapsed: { gone })
    try await stop(echo)
    gone += .seconds(125)
    #expect(await echo.closeIfIdle() == .retry(after: .seconds(25)))
    gone += .seconds(5)
    #expect(await echo.closeIfIdle() == .retry(after: .seconds(20)))
    gone += .seconds(20)
    #expect(await echo.closeIfIdle() == .closed)
  }

  @Test("a Stop holds for its whole time though the Mac's clock is set forward meanwhile")
  func stopOutlastsClockChange() async throws {
    var date = Date(timeIntervalSinceReferenceDate: 0)
    var gone = Duration.zero
    let echo = EchoController.keyless(Preferences(PreferenceStore.inMemory()), now: { date }, elapsed: { gone })
    try await stop(echo)
    date += 3_600
    gone += .seconds(125)
    #expect(await echo.closeIfIdle() == .retry(after: .seconds(25)))
  }

  @Test("sharing that starts again while a Stop still holds waits for it to end first", .timeLimit(.minutes(1)))
  func restartWaitsOutStop() async throws {
    let pauses = HeldPauses()
    defer { pauses.cancelAll() }
    let preferences = Preferences(PreferenceStore.inMemory())
    preferences.shareThisMac = true
    let echo = EchoController.keyless(preferences, elapsed: { .zero }, pause: { try await pauses.pause($0) })
    try await stop(echo)
    echo.resumeSharing()
    await pauses.asked(for: HostService.stopHolds)
  }

  @Test("sharing switched off and on while a Stop still holds waits for it to end first", .timeLimit(.minutes(1)))
  func switchWaitsOutStop() async throws {
    let pauses = HeldPauses()
    defer { pauses.cancelAll() }
    let preferences = Preferences(PreferenceStore.inMemory())
    preferences.shareThisMac = true
    let echo = EchoController.keyless(preferences, elapsed: { .zero }, pause: { try await pauses.pause($0) })
    try await stop(echo)
    echo.send(.share(false))
    echo.send(.share(true))
    await pauses.asked(for: HostService.stopHolds)
  }

  @Test("sharing that starts again while a stop made in macOS still holds waits for it too", .timeLimit(.minutes(1)))
  func restartWaitsOutStopInMacOS() async throws {
    let pauses = HeldPauses()
    defer { pauses.cancelAll() }
    let preferences = Preferences(PreferenceStore.inMemory())
    preferences.shareThisMac = true
    let echo = EchoController.keyless(preferences, elapsed: { .zero }, pause: { try await pauses.pause($0) })
    var using = HostState()
    using.viewer = "Studio"
    await echo.heard(using)
    var stopped = HostState()
    stopped.stops = 1
    await echo.heard(stopped)
    echo.resumeSharing()
    await pauses.asked(for: HostService.stopHolds)
  }

  // The person stops the Mac using this one, and its session ends.
  private func stop(_ echo: EchoController) async throws {
    var using = HostState()
    using.viewer = "Studio"
    await echo.heard(using)
    echo.send(.endSession)
    await echo.heard(HostState())
  }

  @Test("as an install commits the sharing switch holds as it was, and comes back as Echo opens again")
  func handOverHolds() throws {
    let preferences = Preferences(PreferenceStore.inMemory())
    preferences.shareThisMac = true
    let echo = try keyless(preferences)
    #expect(echo.handOver() == HandoffSharing(chosen: true, serving: false))
    echo.send(.share(false))
    #expect(preferences.shareThisMac)
    echo.resumeAfterUpdate()
    echo.send(.share(false))
    #expect(!preferences.shareThisMac)
  }

  @Test("a paired list lost before launch is said as Echo opens")
  func listLost() async throws {
    let echo = try keyed(.unsaved(), seal: try await sealAfterSave())
    #expect(echo.problem == .listLost)
  }

  @Test("Done on a lost list lets it go, so the next launch no longer says it")
  func listLostSeen() async throws {
    let (keeping, seal) = (ListKeeping.unsaved(), try await sealAfterSave())
    let echo = try keyed(keeping, seal: seal)
    echo.send(.pairAgainSeen)
    #expect(echo.problem == nil)
    await eventually { PairedMacsStore(keeping: keeping, seal: seal).loss == nil }
  }

  @Test("a lost list counts as unknown until the person said Done, then Echo reads it again and knows it")
  func listLostUnknown() async throws {
    let (keeping, seal) = (ListKeeping.unsaved(), try await sealAfterSave())
    let echo = try keyed(keeping, seal: seal)
    await echo.refreshMacs()
    #expect(echo.knownMacs == nil)
    echo.send(.pairAgainSeen)
    await eventually { echo.knownMacs != nil }
    #expect(echo.knownMacs == [])
  }

  @Test("a list that couldn't be read is read once more when asked, and only while it is unknown")
  func readsAgainIfUnknown() async throws {
    let readable = Mutex(false)
    let store = PairedMacsStore(keeping: .unsaved(), seal: TestSeal.make { readable.withLock { $0 } })
    let echo = EchoController.keyed(store, preferences: Preferences(choices))
    await echo.refreshMacs()
    #expect(echo.knownMacs == nil)
    readable.withLock { $0 = true }
    echo.readMacsIfUnknown()
    await eventually { echo.knownMacs != nil }
    #expect(echo.knownMacs == [])
  }

  @Test("a key made anew asks to pair again, and lets the list the old key signed go at once")
  func keyMoved() async throws {
    let (keeping, seal) = (ListKeeping.unsaved(), try await sealAfterSave())
    let echo = try keyed(keeping, seal: seal, keyMoved: true)
    #expect(echo.problem == .pairAgain)
    await eventually { PairedMacsStore(keeping: keeping, seal: seal).loss == nil }
  }

  private func idle(stopsUnderway: Int = 0, drainingVisits: Int = 0) -> Bool {
    EchoController.isIdle(
      closed: false,
      stopsUnderway: stopsUnderway,
      host: HostState(),
      visiting: false,
      drainingVisits: drainingVisits
    )
  }

  @Test("an update waits while a visit that ended still lets go of its session")
  func drainingVisitIsBusy() {
    #expect(!idle(drainingVisits: 1))
    #expect(idle())
  }

  @Test("an update waits while sharing switched off still winds down")
  func stoppingServiceIsBusy() {
    #expect(!idle(stopsUnderway: 1))
  }

  @Test("sharing that isn't idle yet opens Echo again, with sharing as the person left it, and lets nothing go")
  func notIdleOpensAgain() async {
    var shut = 0
    var reopened = 0
    var letGo = false
    let answer = await EchoController.close(
      idle: true,
      shut: { shut += 1 },
      sharing: { .retry(after: .seconds(3)) },
      letGo: { letGo = true },
      reopen: { reopened += 1 }
    )
    #expect(answer == .retry(after: .seconds(3)))
    #expect(shut == 1)
    #expect(reopened == 1)
    #expect(!letGo)
  }

  @Test("Echo is shut to sessions before sharing is asked, and lets go once sharing closes")
  func shutsBeforeAsking() async {
    var shut = 0
    var shutWhenAsked: Bool?
    var letGo = false
    let answer = await EchoController.close(
      idle: true,
      shut: { shut += 1 },
      sharing: {
        shutWhenAsked = shut == 1
        return .closed
      },
      letGo: { letGo = true },
      reopen: { Issue.record("Echo opened again once sharing closed") }
    )
    #expect(answer == .closed)
    #expect(shutWhenAsked == true)
    #expect(shut == 1)
    #expect(letGo)
  }

  @Test("an update never closes Echo while a permission Reopen is under way, and leaves it under way")
  func updateLeavesReopen() async throws {
    let echo = try keyless()
    echo.beginReopen()
    #expect(await echo.closeIfIdle() == .retry(after: .zero))
    #expect(echo.reopening)
  }

  @Test("sharing switched off while Echo is closed for an update stays off when Echo opens again")
  func shareOffWhileClosed() async throws {
    let preferences = Preferences(choices)
    preferences.shareThisMac = true
    let echo = try keyless(preferences)
    #expect(await echo.closeIfIdle() == .closed)
    echo.send(.share(false))
    #expect(!preferences.shareThisMac)
  }
}
