import EchoFrontTestSupport
import EchoLink
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoMac

@Suite(.timeLimit(.minutes(1)))
@MainActor
struct PresenceTests {
  @Test("what Presence calls as the person goes away mutes the other Mac's sound", .enabled(if: Frame.pictureDecodes))
  func goingAwayMutes() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: KeyHash.sample("home"), host: KeyHash.sample("Studio"))
    defer { close() }
    let store = PairedMacsStore(keeping: .unsaved(), seal: Identity.sample("home").seal)
    try await store.remember(
      PairedMac(name: "Studio", address: "Studio.local", key: .sample("Studio"), mayConnectHere: false)
    )
    let echo = EchoController.keyed(store, preferences: Preferences(.inMemory()), dial: { _, _, _, _, _ in link })
    let presence = Presence(from: .at(locked: false, onConsole: true))
    presence.mutesVisit(of: echo)
    let visit = try #require(echo.viewer?.visit)
    visit.connect(to: "Studio.local", called: "Studio", expecting: .sample("Studio"))
    try await mac.welcome()
    // Welcomed again as its session begins, as a Mac that can send its sound does.
    try await mac.welcomeAgain()
    try await mac.startPicture()
    try await mac.video.send(.picture())
    mac.answer()
    await untilObserved { visit.shown?.chrome.sound?.look == .muted }
    visit.send(.wantSound(true))
    await untilObserved { visit.shown?.chrome.sound?.look == .starting }
    presence.wentAway()
    await untilObserved { visit.shown?.chrome.sound?.look == .muted }
  }

  @Test("sharing follows the account in front, and a screen that only locks leaves it on")
  func sharingFollowsTheAccount() {
    let held = HeldServing()
    defer { held.endAll() }
    let echo = EchoController.sharing(held)
    let presence = Presence(from: .at(locked: false, onConsole: true))
    presence.sharesInFront(echo)
    presence.noticed(away: true, behind: false)
    #expect(echo.service != nil)
    presence.noticed(away: true, behind: true)
    #expect(echo.service == nil)
    presence.noticed(away: true, behind: false)
    #expect(echo.service != nil)
  }
}
