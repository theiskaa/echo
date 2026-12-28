import EchoFront
import EchoFrontTestSupport
import EchoLink
import EchoTestSupport
import EchoUI
import Foundation
import Synchronization
import Testing

@testable import EchoFront
@testable import EchoHost
@testable import EchoMac

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct MainControllerIntroductionTests {
  // How many times this network was looked at. A look ends at once, or only once it is stopped.
  private final class Looks: Sendable {
    private let count = Mutex(0)

    var made: Int {
      count.withLock { $0 }
    }

    func nearby(endless: Bool = false) -> Nearby {
      Nearby(look: { [self] in
        count.withLock { $0 += 1 }
        if endless {
          // Only its look being stopped ends it.
          try? await HeldPauses()
            .pause(.zero)
        }
        return NearbyLook(macs: [], browse: .underWay(after: .zero))
      })
    }
  }

  func home(_ paired: PairedMac?...) async throws -> ThisMac {
    let identity = Identity.sample("home")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    for mac in paired.compactMap(\.self) {
      try await store.remember(mac)
    }
    return ThisMac(name: "home", identity: identity, store: store)
  }

  // The choices of a person on `step`, or one who skipped.
  func choices(at word: String) -> Preferences {
    let kept = PreferenceStore.inMemory()
    kept.set(word, forKey: "introduction")
    return Preferences(kept)
  }

  func choices(at step: IntroductionStep) -> Preferences {
    choices(at: step.rawValue)
  }

  // Whatever follows a change made before this has run.
  func turn() async {
    await Task { @MainActor in }
      .value
  }

  private func shares(_ main: MainController) -> Bool? {
    guard case .uses(let shares, _, _, _) = main.state.introduction?.body else {
      return nil
    }
    return shares
  }

  @Test("no page before the last looks for Macs, whoever asks, and on the last only the person or the page does")
  func holdsLooks() async throws {
    let early = MainController.bare(choices(at: .allow), thisMac: .success(try await home()))
    early.lookForMacs()
    early.send(.lookAgain)
    #expect(!early.echo.isLooking)
    let last = MainController.bare(choices(at: .add), thisMac: .success(try await home()))
    last.lookForMacs()
    #expect(!last.echo.isLooking)
    last.send(.lookAgain)
    #expect(last.echo.isLooking)
  }

  @Test("the last page looks as it comes, then every 3 s, and starts afresh as the window comes back in front")
  func looksOnLastPage() async throws {
    let looks = Looks()
    let pauses = HeldPauses()
    defer { pauses.cancelAll() }
    let main = MainController.bare(
      choices(at: .allow),
      thisMac: .success(try await home()),
      nearby: looks.nearby(),
      pause: { try await pauses.pause($0) }
    )
    main.keyChanged(isKey: true)
    main.send(.introduction(.next))
    await pauses.asked(for: IntroductionLook.first)
    #expect(looks.made == 0)
    pauses.end(IntroductionLook.first)
    for made in 1...2 {
      await pauses.asked(for: IntroductionLook.again)
      #expect(looks.made == made)
      pauses.end(IntroductionLook.again)
    }
    await pauses.asked(for: IntroductionLook.again)
    main.keyChanged(isKey: false)
    await turn()
    #expect(pauses.holding(IntroductionLook.again) == 0)
    main.keyChanged(isKey: true)
    await pauses.asked(for: IntroductionLook.first)
    main.send(.introduction(.back))
    await turn()
    #expect(pauses.holding(IntroductionLook.first) == 0)
  }

  @Test("once the last page's list has a row, the looks it makes by itself end")
  func looksEndWithARow() async throws {
    let looks = Looks()
    let pauses = HeldPauses()
    defer { pauses.cancelAll() }
    let home = try await home()
    let main = MainController.bare(
      choices(at: .add),
      thisMac: .success(home),
      nearby: looks.nearby(),
      pause: { try await pauses.pause($0) }
    )
    await untilObserved { main.echo.macsKnown != nil }
    try await home.store.remember(
      PairedMac(name: "work", address: "work.local", key: .sample("work"), mayConnectHere: false)
    )
    await main.echo.refreshMacs()
    main.keyChanged(isKey: true)
    await pauses.asked(for: IntroductionLook.first)
    pauses.end(IntroductionLook.first)
    await untilObserved { main.introduction.lookedHere && !main.echo.isLooking }
    await turn()
    #expect(looks.made == 1)
    #expect(pauses.holding(IntroductionLook.again) == 0)
  }

  @Test("coming back in front on the last page stops the look under way, which can't tell what the person answered")
  func stopsLookOnReturn() async throws {
    let pauses = HeldPauses()
    defer { pauses.cancelAll() }
    let main = MainController.bare(
      choices(at: .add),
      thisMac: .success(try await home()),
      nearby: Looks()
        .nearby(endless: true),
      pause: { try await pauses.pause($0) }
    )
    main.keyChanged(isKey: true)
    await pauses.asked(for: IntroductionLook.first)
    pauses.end(IntroductionLook.first)
    await untilObserved { main.echo.isLooking }
    main.keyChanged(isKey: false)
    await turn()
    #expect(main.echo.isLooking)
    main.keyChanged(isKey: true)
    await untilObserved { !main.echo.isLooking }
    await pauses.asked(for: IntroductionLook.first)
  }

  @Test("Back stops the last page's look under way, and Done lets it go on for the window")
  func stopsLookOnBack() async throws {
    for (event, isLooking) in [(IntroductionEvent.back, false), (.next, true)] {
      let pauses = HeldPauses()
      defer { pauses.cancelAll() }
      let main = MainController.bare(
        choices(at: .add),
        thisMac: .success(try await home()),
        nearby: Looks()
          .nearby(endless: true),
        pause: { try await pauses.pause($0) }
      )
      main.keyChanged(isKey: true)
      await pauses.asked(for: IntroductionLook.first)
      pauses.end(IntroductionLook.first)
      await untilObserved { main.echo.isLooking }
      main.send(.introduction(event))
      await turn()
      #expect(main.echo.isLooking == isLooking)
    }
  }

  @Test("opened again on the last page with something paired there is nothing left to do, but pairing leaves it up")
  func pairedThenQuit() async throws {
    let preferences = choices(at: .add)
    let home = try await home()
    let main = MainController.bare(preferences, thisMac: .success(home))
    await untilObserved { main.echo.macsKnown != nil }
    try await home.store.remember(PairedMac(name: "phone", address: nil, key: .sample("phone"), mayConnectHere: true))
    await main.echo.refreshMacs()
    #expect(!main.echo.macs.isEmpty)
    #expect(preferences.shared.introduction.step == .add)
    for (step, standing) in [(IntroductionStep.add, IntroductionProgress.Standing.done), (.allow, .at(.allow))] {
      let again = choices(at: step)
      let relaunched = MainController.bare(again, thisMac: .success(home))
      await untilObserved { relaunched.echo.macsKnown != nil }
      await turn()
      #expect(again.shared.introduction.standing == standing)
    }
  }

  @Test("a device let in while the welcome shows ends the introduction, but one paired before Echo opened doesn't")
  func pairedOnWelcome() async throws {
    let preferences = choices(at: .welcome)
    let home = try await home(PairedMac(name: "work", address: "work", key: .sample("work"), mayConnectHere: false))
    let main = MainController.bare(preferences, thisMac: .success(home))
    await untilObserved { !main.echo.macs.isEmpty }
    await main.echo.refreshMacs()
    await turn()
    #expect(preferences.shared.introduction.step == .welcome)
    try await home.store.remember(PairedMac(name: "phone", address: nil, key: .sample("phone"), mayConnectHere: true))
    await main.echo.refreshMacs()
    #expect(preferences.shared.introduction.standing == .done)
  }

  @Test("a paired list that can't be read for a moment neither ends the welcome nor keeps a Mac shared before off")
  func listUnreadForMoment() async throws {
    let readable = Mutex(true)
    let store = PairedMacsStore(keeping: .unsaved(), seal: TestSeal.make { readable.withLock { $0 } })
    try await store.remember(PairedMac(name: "phone", address: nil, key: .sample("phone"), mayConnectHere: true))
    readable.withLock { $0 = false }
    let preferences = choices(at: .welcome)
    preferences.shareThisMac = true
    let held = HeldServing()
    defer { held.endAll() }
    let echo = EchoController.keyed(store, preferences: preferences, serving: held.serving)
    for isReadable in [false, true, false, true] {
      readable.withLock { $0 = isReadable }
      await echo.refreshMacs()
      #expect(echo.macsKnown == isReadable)
      #expect(preferences.shared.introduction.step == .welcome)
    }
    #expect(echo.sharing)
  }

  @Test("sharing chosen here is kept, but off until it starts with the last page's first look, after a relaunch too")
  func sharesOnLastPage() async throws {
    let kept = PreferenceStore.inMemory()
    kept.set(IntroductionStep.use.rawValue, forKey: "introduction")
    let held = HeldServing()
    defer { held.endAll() }
    let main = MainController.bare(Preferences(kept), thisMac: .success(try await home()), serving: held.serving)
    main.send(.introduction(.next))
    await turn()
    #expect(!main.echo.sharing)
    #expect(main.echo.service == nil)
    let pauses = HeldPauses()
    defer { pauses.cancelAll() }
    let again = MainController.bare(
      Preferences(kept),
      thisMac: .success(try await home()),
      serving: held.serving,
      pause: { try await pauses.pause($0) }
    )
    #expect(again.introduction.facts?.step == .allow)
    #expect(again.introduction.facts?.shares == true)
    #expect(!again.echo.sharing)
    #expect(again.echo.service == nil)
    #expect(again.echo.problem == nil)
    again.keyChanged(isKey: true)
    again.send(.introduction(.next))
    await pauses.asked(for: IntroductionLook.first)
    #expect(again.echo.service == nil)
    pauses.end(IntroductionLook.first)
    await held.ran(1)
    again.send(.introduction(.back))
    await turn()
    #expect(held.log == [.run(1)])
  }

  @Test("sharing the last page is left before starts at once on Done, and after Back or closing still waits")
  func leavesBeforeFirstLook() async throws {
    let leaves: [(shares: Bool, (MainController) -> Void)] = [
      (true, { $0.send(.introduction(.next)) }),
      (false, { $0.send(.introduction(.back)) }),
      (false, { $0.keyChanged(isKey: false) }),
    ]
    for (shares, leave) in leaves {
      let preferences = choices(at: .add)
      preferences.shareThisMac = true
      let held = HeldServing()
      let pauses = HeldPauses()
      defer {
        held.endAll()
        pauses.cancelAll()
      }
      let main = MainController.bare(
        preferences,
        thisMac: .success(try await home()),
        serving: held.serving,
        pause: { try await pauses.pause($0) }
      )
      main.keyChanged(isKey: true)
      await pauses.asked(for: IntroductionLook.first)
      leave(main)
      await turn()
      #expect((main.echo.service != nil) == shares)
      #expect(main.echo.sharingWaits != shares)
    }
  }

  @Test("sharing that waits is off in the menu bar, with nothing said to have failed, and one press starts it")
  func offWhileItWaits() async throws {
    for step in IntroductionProgress.mac {
      let preferences = choices(at: step)
      preferences.shareThisMac = true
      let held = HeldServing()
      defer { held.endAll() }
      let main = MainController.bare(preferences, thisMac: .success(try await home()), serving: held.serving)
      #expect(!main.echo.panel(permissions: [:], macOS: .tahoe).isSharing)
      #expect(main.echo.glyph == .idle)
      #expect(main.introduction.facts?.sharingWaits == true)
      main.send(.panel(.share(true)))
      #expect(main.echo.panel(permissions: [:], macOS: .tahoe).isSharing)
      #expect(main.echo.glyph == .sharing)
      #expect(main.introduction.facts?.sharingWaits == false)
      await held.ran(1)
    }
  }

  @Test("sharing that ran before starts again as Echo opens, on a page before the last too")
  func sharesAfterRelaunch() async throws {
    let kept = PreferenceStore.inMemory()
    kept.set(IntroductionStep.allow.rawValue, forKey: "introduction")
    let held = HeldServing()
    defer { held.endAll() }
    let main = MainController.bare(Preferences(kept), thisMac: .success(try await home()), serving: held.serving)
    main.echo.send(.share(true))
    await held.ran(1)
    let again = MainController.bare(Preferences(kept), thisMac: .success(try await home()), serving: held.serving)
    #expect(again.introduction.facts?.step == .allow)
    #expect(again.echo.sharing)
    #expect(again.echo.service != nil)
  }

  @Test("opened on the welcome again, a Mac that shares with something paired shares through every page")
  func sharesThroughPages() async throws {
    let phone = PairedMac(name: "phone", address: nil, key: .sample("phone"), mayConnectHere: true)
    let preferences = choices(at: .welcome)
    preferences.shareThisMac = true
    let held = HeldServing()
    defer { held.endAll() }
    let main = MainController.bare(preferences, thisMac: .success(try await home(phone)), serving: held.serving)
    await held.ran(1)
    for step in IntroductionProgress.mac {
      #expect(preferences.shared.introduction.step == step)
      #expect(main.echo.sharing)
      main.send(.introduction(.next))
      await turn()
    }
    #expect(held.log == [.run(1)])
  }

  @Test("Not Now makes the look and the check for updates the window opening held back, once, while it is open")
  func afterSkip() async throws {
    for isOpen in [true, false] {
      let looks = Looks()
      var checks = 0
      let main = MainController.bare(
        choices(at: .use),
        thisMac: .success(try await home()),
        nearby: looks.nearby(),
        checkUpdates: { checks += 1 }
      )
      main.introduction.windowIsOpen = isOpen
      main.send(.introduction(.skip))
      await turn()
      #expect(checks == (isOpen ? 1 : 0))
      await untilObserved { !main.echo.isLooking }
      #expect(looks.made == (isOpen ? 1 : 0))
    }
  }

  @Test("someone with a Mac paired before there was an introduction sees no page of it, and is looked for as ever")
  func usedBefore() async throws {
    let mac = PairedMac(name: "work", address: "work.local", key: .sample("work"), mayConnectHere: false)
    var checks = 0
    let preferences = Preferences(PreferenceStore.inMemory())
    let main = MainController.bare(
      preferences,
      thisMac: .success(try await home(mac)),
      introduced: false,
      nearby: Looks()
        .nearby(endless: true),
      checkUpdates: { checks += 1 }
    )
    main.introduction.windowIsOpen = true
    main.lookForMacs()
    #expect(!main.echo.isLooking)
    await untilObserved { preferences.shared.introduction.standing != .reading }
    #expect(preferences.shared.introduction.standing == .done)
    #expect(main.state.introduction == nil)
    await turn()
    #expect(checks == 1)
    #expect(main.echo.isLooking)
  }

  @Test("a person new to Echo is welcomed once the paired list was read, and one it can't be read for is let be")
  func welcomes() async throws {
    let new = Preferences(PreferenceStore.inMemory())
    let main = MainController.bare(new, thisMac: .success(try await home()), introduced: false)
    #expect(main.state.introduction == nil)
    await untilObserved { new.shared.introduction.step == .welcome }
    #expect(main.state.introduction?.frame.step == .welcome)
    let unread = Preferences(PreferenceStore.inMemory())
    let store = PairedMacsStore(keeping: .unsaved(), seal: TestSeal.make { false })
    let locked = ThisMac(name: "home", identity: .sample("home"), store: store)
    let other = MainController.bare(unread, thisMac: .success(locked), introduced: false)
    await untilObserved { unread.shared.introduction.standing != .reading }
    #expect(unread.shared.introduction.standing == .unread)
    other.lookForMacs()
    #expect(other.echo.isLooking)
  }

  @Test("with no key to pair with, or choices that can't be read, no page shows and updates are checked as ever")
  func setAside() throws {
    let keyless = choices(at: .use)
    #expect(MainController.bare(keyless).state.introduction == nil)
    #expect(keyless.shared.introduction.isOver)
    let saved = try PreferencesTests.saved(["shareThisMac": true])
    try Data("not a list".utf8)
      .write(to: saved)
    #expect(Preferences(PreferenceStore.inMemory(), saved: saved).shared.introduction.isOver)
  }

  @Test("what this Mac is for changes only on Continue, and the page shows it again after Back and after a relaunch")
  func choosesUse() async throws {
    let kept = PreferenceStore.inMemory()
    kept.set(IntroductionStep.use.rawValue, forKey: "introduction")
    let preferences = Preferences(kept)
    let held = HeldServing()
    defer { held.endAll() }
    let main = MainController.bare(preferences, thisMac: .success(try await home()), serving: held.serving)
    #expect(shares(main) == true)
    main.send(.introduction(.share(false)))
    #expect(shares(main) == false)
    main.send(.introduction(.share(true)))
    #expect(!preferences.shareThisMac)
    main.send(.introduction(.next))
    #expect(preferences.shareThisMac)
    main.send(.introduction(.back))
    main.send(.introduction(.share(false)))
    #expect(preferences.shareThisMac)
    main.send(.introduction(.next))
    #expect(!preferences.shareThisMac)
    main.send(.introduction(.back))
    await turn()
    #expect(shares(main) == false)
    let relaunched = MainController.bare(Preferences(kept), thisMac: .success(try await home()))
    #expect(shares(relaunched) == false)
  }

  @Test("a pick that Continue never took is gone once the person comes back to the page")
  func forgetsPick() async throws {
    let main = MainController.bare(choices(at: .use), thisMac: .success(try await home()))
    main.send(.introduction(.share(false)))
    main.send(.introduction(.back))
    await turn()
    main.send(.introduction(.next))
    #expect(shares(main) == true)
  }

  @Test("while an update hands sharing over, Continue chooses nothing and the page stays")
  func handingOver() async throws {
    let preferences = choices(at: .use)
    let main = MainController.bare(preferences, thisMac: .success(try await home()))
    main.echo.handingOver = true
    main.send(.introduction(.next))
    #expect(preferences.shared.introduction.step == .use)
    #expect(!preferences.sharingChosen)
  }

  @Test("Not Now leaves Finish setting up in the sidebar, which puts the sidebar away for the page it opens")
  func skipsThenResumes() async throws {
    let main = MainController.bare(choices(at: .welcome), thisMac: .success(try await home()))
    main.send(.introduction(.skip))
    #expect(main.state.introduction == nil)
    #expect(main.state.sidebar.finishing != nil)
    main.resized(to: CGSize(width: 600, height: 600))
    main.toggleSidebar()
    #expect(main.overlayShown)
    main.send(.introduction(.resume))
    #expect(main.state.introduction?.frame.step == .use)
    #expect(!main.overlayShown)
  }

  @Test("skipped with this Mac shared or something paired, nothing is left to finish, and what was shared starts")
  func nothingLeft() async throws {
    let shared = choices(at: .allow)
    shared.shareThisMac = true
    let held = HeldServing()
    defer { held.endAll() }
    let main = MainController.bare(shared, thisMac: .success(try await home()), serving: held.serving)
    #expect(main.echo.service == nil)
    main.send(.introduction(.skip))
    #expect(shared.shared.introduction.standing == .done)
    await held.ran(1)
    let paired = choices(at: "skipped")
    let phone = PairedMac(name: "phone", address: nil, key: .sample("phone"), mayConnectHere: true)
    let other = MainController.bare(paired, thisMac: .success(try await home(phone)))
    #expect(other.state.sidebar.finishing != nil)
    await untilObserved { paired.shared.introduction.standing == .done }
  }

  @Test("a visit that shows its Mac ends the introduction, with no look or check over it")
  func endsWithPicture() async throws {
    let preferences = choices(at: .add)
    var checks = 0
    let main = MainController.bare(preferences, thisMac: .success(try await home()), checkUpdates: { checks += 1 })
    main.introduction.windowIsOpen = true
    main.echo.viewer?.visit.shown = .office(letIn: false)
    await turn()
    #expect(preferences.shared.introduction.step == .add)
    main.echo.viewer?.visit.shown = .office()
    #expect(main.state.introduction == nil)
    await untilObserved { preferences.shared.introduction.standing == .done }
    await turn()
    #expect(checks == 0)
    #expect(!main.echo.isLooking)
  }

  @Test("the page of permissions says Echo is back only until the person leaves it, and no other page does")
  func saysItIsBack() async throws {
    let main = MainController.bare(choices(at: .allow), thisMac: .success(try await home()))
    main.introduction.cameBack()
    #expect(main.introduction.facts?.isBack == true)
    main.send(.introduction(.next))
    await turn()
    main.send(.introduction(.back))
    #expect(main.introduction.facts?.isBack == false)
    let other = MainController.bare(choices(at: .use), thisMac: .success(try await home()))
    other.introduction.cameBack()
    other.send(.introduction(.next))
    #expect(other.introduction.facts?.isBack == false)
  }

  @Test("a permission's button does what Settings' does, and the page waits for it until the person leaves")
  func waitsForPermission() async throws {
    var sent: [SettingsEvent] = []
    let main = MainController.bare(
      choices(at: .allow),
      thisMac: .success(try await home()),
      settings: { sent.append($0) }
    )
    #expect(main.introduction.facts?.asked.waiting == [])
    for _ in 1...2 {
      main.send(.introduction(.settings(.allow(Permission.accessibility.rawValue))))
    }
    #expect(sent == [.allow(Permission.accessibility.rawValue)])
    #expect(main.introduction.facts?.asked.waiting == [.accessibility])
    main.send(.introduction(.back))
    await turn()
    main.send(.introduction(.next))
    #expect(main.introduction.facts?.asked.waiting == [])
  }

  @Test("a permission the guide goes on to by itself is waited for, once Echo reopened too, until it is on")
  func waitsForGuide() async throws {
    final class Granted {
      var on: Set<Permission> = []
    }
    let granted = Granted()
    let permissions = PermissionWatch(read: { granted.on.contains($0) })
    let preferences = choices(at: .allow)
    let mark = { (permission: Permission, at: TimeInterval) in
      GuideMark(
        permission: permission,
        origin: .introduction,
        dropped: false,
        at: Date(timeIntervalSinceReferenceDate: at)
      )
    }
    // As the copy before it left it, which the guide picks up a moment after the window's controller is made.
    preferences.guideMark = mark(.accessibility, 0)
    let main = MainController.bare(preferences, thisMac: .success(try await home()), permissions: permissions)
    #expect(main.introduction.facts?.asked.waiting == [])
    preferences.guideMark = mark(.accessibility, 1)
    await turn()
    #expect(main.introduction.facts?.asked.waiting == [.accessibility])
    granted.on = [.accessibility]
    permissions.refresh()
    preferences.guideMark = mark(.screenRecording, 2)
    await turn()
    #expect(main.introduction.facts?.asked.waiting == [.screenRecording])
    preferences.guideMark = nil
    await turn()
    #expect(main.introduction.facts?.asked.waiting == [.screenRecording])
  }

  @Test("Pair… goes to the pair page once the introduction is over, and leaves its page alone before")
  func addsMac() async throws {
    let mac = PairedMac(name: "work", address: "work.local", key: .sample("work"), mayConnectHere: false)
    let main = MainController.bare(choices(at: "done"), thisMac: .success(try await home(mac)))
    await untilObserved { !main.echo.macs.isEmpty }
    #expect(main.state.sidebar.selected != .add)
    main.addMac()
    #expect(main.state.sidebar.selected == .add)
    let introducing = MainController.bare(choices(at: .use), thisMac: .success(try await home()))
    introducing.addMac()
    #expect(introducing.session.chosen == nil)
  }

  @Test("while a page shows, the menus' sidebar and command palette rest")
  func menusRest() async throws {
    let window = KeyWindow()
    for step in [nil, IntroductionStep.use] {
      let preferences = choices(at: step?.rawValue ?? "done")
      let main = MainController.bare(preferences, thisMac: .success(try await home()))
      let actions = MainMenuActions(
        main: main,
        settings: Later { .bare(.bare(Preferences(PreferenceStore.inMemory()))) },
        mainIsKey: { true },
        sheetIsKey: { false },
        checkUpdates: {},
        showWindow: {}
      )
      let palette = PaletteController(
        echo: main.echo,
        preferences: preferences,
        actions: actions,
        showDisplay: { _ in },
        covered: { false },
        host: { window },
        holdInput: { _ in }
      )
      #expect(palette.applies == (step == nil))
      #expect(actions.sidebarShown() == (step == nil ? true : nil))
      actions.toggleSidebar()
      #expect(main.sidebarShown == (step != nil))
    }
  }
}
