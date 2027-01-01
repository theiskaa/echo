import EchoFront
import EchoHost
import EchoLink
import EchoTestSupport
import EchoUI
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoFront
@testable import EchoMac

@MainActor
struct MainPresenterTests {
  private func listed(
    _ name: String,
    at address: String? = nil,
    online: Bool? = true,
    sharing: Bool? = true,
    otherKey: Bool = false,
    key: KeyHash? = nil
  ) -> ListedMac {
    let address = address ?? name
    return ListedMac(
      id: address,
      name: name,
      address: address,
      online: online,
      sharing: sharing,
      otherKey: otherKey,
      pairedKey: key
    )
  }

  private func page(_ shown: MainState) -> MacPageState? {
    guard case .mac(let page) = shown.stage else {
      return nil
    }
    return page
  }

  private func state(
    macs: [ListedMac] = [],
    unpaired: Set<String> = [],
    routes: [String: MacRoute] = [:],
    openedHere: [String: PairedMac] = [:],
    sharing: Bool = true,
    host: HostState = HostState(),
    permissions: [Permission: Bool] = [.screenRecording: true, .accessibility: true],
    asked: Set<Permission> = [],
    reopening: Bool = false,
    problem: Problem? = nil,
    looking: Bool = false,
    opening: String? = nil,
    visiting: String? = nil,
    visit: VisitShown? = nil,
    looks: MacLooks = MacLooks(),
    session: MainSession = MainSession(sidebar: SidebarFit(hidden: false))
  ) -> MainState {
    let facts = facts(
      macs: macs,
      unpaired: unpaired,
      routes: routes,
      openedHere: openedHere,
      sharing: sharing,
      host: host,
      permissions: permissions,
      asked: asked,
      reopening: reopening,
      problem: problem,
      looking: looking,
      opening: opening,
      visiting: visiting,
      visit: visit,
      looks: looks
    )
    return MainPresenter.state(facts, session: session)
  }

  private func facts(
    macs: [ListedMac] = [],
    unpaired: Set<String> = [],
    routes: [String: MacRoute] = [:],
    openedHere: [String: PairedMac] = [:],
    sharing: Bool = true,
    host: HostState = HostState(),
    permissions: [Permission: Bool] = [.screenRecording: true, .accessibility: true],
    asked: Set<Permission> = [],
    reopening: Bool = false,
    problem: Problem? = nil,
    looking: Bool = false,
    opening: String? = nil,
    visiting: String? = nil,
    visit: VisitShown? = nil,
    looks: MacLooks = MacLooks()
  ) -> MainFacts {
    let panel = PanelPresenter.state(
      PanelFacts(
        sharing: sharing,
        host: host,
        since: nil,
        macs: macs,
        connection: opening.map(Connection.opening) ?? .idle,
        problem: problem,
        looking: looking,
        visiting: visiting,
        visit: visit,
        looks: looks,
        now: .now,
        permissions: permissions,
        asked: asked,
        reopening: reopening
      )
    )
    return MainFacts(
      panel: panel,
      macs: macs,
      macsKnown: true,
      pages: PageFacts(here: .mac, unpaired: unpaired, routes: routes, openedHere: openedHere),
      name: looks.thisDevice.shownName(own: "MacBook Pro"),
      icon: looks.thisDevice.shownIcon(own: "MacBook Pro"),
      looks: looks,
      canLook: true,
      looking: looking,
      permissions: permissions,
      asked: asked,
      reopening: reopening,
      pictureBlocked: host.pictureBlocked,
      opening: opening,
      visiting: visiting,
      visit: visit
    )
  }

  private func picture() -> Watching {
    var watching = Watching(name: "Office")
    watching.display = DisplayInfo.retina(id: 1, name: "D", width: 1512, height: 982)
    watching.pictureShown = true
    return watching
  }

  private func shown(_ phase: VisitPhase? = nil, onStage: Bool, connectingShown: Bool = true) -> VisitShown {
    var chrome = VisitShown.officeChrome(phase ?? .connected(picture()))
    if !connectingShown, case .connecting = phase {
      chrome.message = nil
    }
    var ended = false
    if case .ended = phase {
      ended = true
    }
    return VisitShown(
      address: "Office",
      choiceID: "Office",
      serial: 1,
      chrome: chrome,
      letIn: phase == nil || ended,
      ended: ended,
      onStage: onStage,
      pulse: 0
    )
  }

  @Test("the window's status color is the panel's")
  func statusColor() {
    var facts = facts()
    facts.panel.statusColor = .purple
    #expect(MainPresenter.state(facts, session: MainSession(sidebar: SidebarFit(hidden: false))).statusColor == .purple)
  }

  @Test("the picture's room stays the same as the sidebar shows over the card, so the picture never restarts")
  func pictureRoom() {
    var session = MainSession(sidebar: SidebarFit(hidden: false))
    session.size = CGSize(width: 1120, height: 728)
    let beside = state(session: session)
    session.sidebar = SidebarFit(hidden: false, hasRoom: false, overlay: true)
    #expect(state(session: session).pictureRoom == beside.pictureRoom)
  }

  @Test("a page of the introduction leaves the picture's room and the sidebar as they are, and no key a thing to do")
  func introduction() {
    var facts = facts(macs: [listed("Office"), listed("Studio")])
    let session = MainSession(sidebar: SidebarFit(hidden: false))
    let without = MainPresenter.state(facts, session: session)
    facts.introduction = .fresh(at: .add)
    let with = MainPresenter.state(facts, session: session)
    #expect(with.introduction != nil)
    #expect(with.pictureRoom == without.pictureRoom)
    #expect(with.sidebar == without.sidebar)
    #expect(with.stage == .reading)
    #expect(with.header == MainPresenter.noHeader)
    for key in [KeyCode.up, KeyCode.down, KeyCode.returnKey] {
      #expect(MainKeys.event(keyCode: key, on: with) == nil)
    }
  }

  @Test("the introduction gives way in the same draw as a visit's picture comes, and not while it still connects")
  func introductionEnds() {
    var facts = facts(macs: [listed("Office")], visiting: "Office", visit: shown(.connecting, onStage: false))
    facts.introduction = .fresh(at: .add)
    let session = MainSession(sidebar: SidebarFit(hidden: false))
    let connecting = MainPresenter.state(facts, session: session)
    #expect(connecting.introduction != nil)
    #expect(connecting.stage == .reading)
    facts.visit = shown(onStage: true)
    let picture = MainPresenter.state(facts, session: session)
    #expect(picture.introduction == nil)
    #expect(picture.stage == .picture)
  }

  @Test("the sidebar offers to finish setting up only once it was skipped")
  func finishing() {
    var facts = facts()
    let session = MainSession(sidebar: SidebarFit(hidden: false))
    #expect(MainPresenter.state(facts, session: session).sidebar.finishing == nil)
    facts.offersFinishing = true
    #expect(MainPresenter.state(facts, session: session).sidebar.finishing?.title == MacIntroductionWords.finish)
  }

  @Test("in full screen the full-screen button says it leaves full screen, with the symbol that does")
  func fullScreen() {
    var session = MainSession(sidebar: SidebarFit(hidden: false))
    let windowed = state(macs: [listed("Office")], visiting: "Office", visit: shown(onStage: true), session: session)
    _ = session.fullScreen.enter(from: .zero, within: nil, screen: 1, barStays: false)
    session.fullScreen.land(isFullScreen: true, band: .zero)
    let full = state(macs: [listed("Office")], visiting: "Office", visit: shown(onStage: true), session: session)
    #expect(windowed.header.controls?.fullScreen == ViewerWords.fullScreen)
    #expect(full.header.controls?.fullScreen == ViewerWords.exitFullScreen)
    #expect(full.header.controls?.fullScreenSymbol != windowed.header.controls?.fullScreenSymbol)
  }

  @Test("the Mac being opened keeps its page, with Open greyed out until connecting shows")
  func opening() {
    let shown = state(macs: [listed("Office")], opening: "Office", visiting: "Office")
    #expect(page(shown)?.open == MacWords.open)
    #expect(page(shown)?.canOpen == false)
    #expect(shown.sidebar.macs.first?.detail == MacWords.connecting)
    #expect(shown.sidebar.macs.first?.open == MacWords.open)
  }

  @Test("the page of a Mac offline or not shared looks again in Open's place, which waits while a look runs")
  func looksAgain() {
    let away = [listed("Air", online: false, sharing: nil), listed("Air", sharing: false)]
    for air in away {
      let rest = page(state(macs: [air]))
      #expect(rest?.look == LookAgainState(title: MacWords.lookAgain, isLooking: false))
      #expect(page(state(macs: [air], looking: true))?.look?.isLooking == true)
      #expect(page(state(macs: [air], opening: "Air"))?.look == nil)
    }
    #expect(page(state(macs: [listed("Office")]))?.look == nil)
  }

  @Test("while another Mac is open here, a Mac's page says Switch, as its row does")
  func switching() {
    let shown = state(macs: [listed("Office"), listed("Studio")], visiting: "Studio")
    #expect(page(shown)?.open == MacWords.switchTo)
    #expect(shown.sidebar.macs.first?.open == MacWords.switchTo)
  }

  @Test("a Mac not yet paired offers Pair and says opening it asks")
  func notPaired() {
    var session = MainSession(sidebar: SidebarFit(hidden: false))
    session.chosen = .mac(choiceID: "Office")
    let shown = state(macs: [listed("Office")], unpaired: ["Office"], session: session)
    guard case .mac(let page) = shown.stage else {
      Issue.record("no Mac's page")
      return
    }
    #expect(page.canOpen)
    #expect(page.open == MainWords.pairMac)
    #expect(page.badge?.tone == .ready)
    #expect(page.note == MacWords.asksToAllow(here: .mac))
  }

  @Test("the page of a Mac that didn't answer says Try Again, which opens it, also while it does")
  func triesAgain() {
    let away = listed("Office", online: nil, sharing: false)
    let rest = state(macs: [away])
    #expect(page(rest)?.open == MainWords.tryAgain)
    #expect(rest.open == .open(id: "Office"))
    #expect(page(state(macs: [away], opening: "Office"))?.open == MainWords.tryAgain)
    #expect(page(state(macs: [away, listed("Studio")], visiting: "Studio"))?.open == MacWords.switchTo)
  }

  private func pairPage(_ shown: MainState) -> PairPageState? {
    guard case .pair(let page) = shown.stage else {
      return nil
    }
    return page
  }

  @Test("with no Macs the card says how to pair the first, and Look Again is its main button once no look is under way")
  func noMacs() throws {
    let empty = state()
    let page = try #require(pairPage(empty))
    #expect(page.title == MainWords.pairFirstTitle)
    #expect(page.nearby == nil)
    #expect(page.look == LookAgainState(title: MacWords.lookAgain, isLooking: false, isMain: true))
    #expect(empty.sidebar.selected == nil)
    let looking = try #require(pairPage(state(looking: true)))
    #expect(looking.look == LookAgainState(title: MacWords.lookingAgain, isLooking: true))
  }

  @Test("as Echo opens the card waits for the paired Macs, and while they can't be read nothing says there are none")
  func macsUnknown() throws {
    var facts = facts()
    let session = MainSession(sidebar: SidebarFit(hidden: false))
    facts.macsKnown = nil
    #expect(MainPresenter.state(facts, session: session).stage == .reading)
    facts.macsKnown = false
    let shown = MainPresenter.state(facts, session: session)
    #expect(try #require(pairPage(shown)).title == MainWords.pairTitle)
  }

  @Test(
    "with no key to look with the pair page gives the key's recovery alone, as there is nothing to look for or share"
  )
  func noKey() throws {
    var facts = facts(sharing: false)
    facts.canLook = false
    facts.macsKnown = nil
    let session = MainSession(sidebar: SidebarFit(hidden: false))
    let page = try #require(pairPage(MainPresenter.state(facts, session: session)))
    #expect(page.title == MainWords.cantLook)
    #expect(page.line == LinkError.identityUnavailable.description)
    #expect(page.look == nil)
    #expect(page.code == nil)
  }

  @Test("the Macs found that this one isn't paired with stand apart from the person's own in the sidebar")
  func nearbyApart() {
    let macs = [listed("Office"), listed("Studio"), listed("Mac mini")]
    let sidebar = state(macs: macs, unpaired: ["Studio"]).sidebar
    #expect(sidebar.macs.map(\.id) == ["Office", "Mac mini"])
    #expect(sidebar.nearby.map(\.id) == ["Studio"])
  }

  @Test("with no row chosen the first of the person's own is; with none, the pair page stays and lists those nearby")
  func firstChosen() throws {
    let macs = [listed("Studio"), listed("Office")]
    #expect(state(macs: macs, unpaired: ["Studio"]).sidebar.selected == .mac("Office"))
    let nearbyOnly = { (session: MainSession) in
      self.state(macs: macs, unpaired: ["Studio", "Office"], session: session)
    }
    var session = MainSession(sidebar: SidebarFit(hidden: false))
    #expect(nearbyOnly(session).sidebar.selected == nil)
    let page = try #require(pairPage(nearbyOnly(session)))
    #expect(page.title == MainWords.pairFirstTitle)
    #expect(page.nearby?.macs.map(\.id) == ["Studio", "Office"])
    session.chosen = .mac(choiceID: "Office")
    let chosen = nearbyOnly(session).sidebar
    #expect(chosen.selected == .mac("Office"))
    #expect(chosen.rows.contains(.mac("Office")))
  }

  @Test("a device nearby is listed once while the pair page is open, on the page, each with Pair")
  func nearbyMacs() throws {
    var session = MainSession(sidebar: SidebarFit(hidden: false))
    session.chosen = .add
    let macs = [listed("Office"), listed("Studio"), listed("Mac mini")]
    let shown = state(macs: macs, unpaired: ["Studio", "Mac mini"], opening: "Mac mini", session: session)
    #expect(shown.sidebar.selected == .add)
    let page = try #require(pairPage(shown))
    #expect(page.title == MainWords.pairTitle)
    #expect(page.look?.isMain == false)
    #expect(page.nearby?.macs.map(\.id) == ["Studio", "Mac mini"])
    #expect(page.nearby?.macs.map(\.canPair) == [true, false])
    #expect(page.line == MainWords.notHere)
    #expect(shown.sidebar.nearby.isEmpty)
    #expect(shown.sidebar.macs.map(\.id) == ["Office"])
  }

  @Test("with every Mac found already the person's, the pair page lists none and Look Again is its one main button")
  func allPaired() throws {
    var session = MainSession(sidebar: SidebarFit(hidden: false))
    session.chosen = .add
    let page = try #require(pairPage(state(macs: [listed("Office")], session: session)))
    #expect(page.nearby == nil)
    #expect(page.look?.isMain == true)
  }

  @Test("the pair page's row for a code says it turns sharing on first while this Mac isn't shared")
  func codeRow() throws {
    let code = { (sharing: Bool) in pairPage(state(sharing: sharing))?.code }
    #expect(code(false)?.detail == MainWords.sharesThenCode)
    #expect(code(true)?.detail == PairCodeWords.rowDetail)
  }

  @Test("someone using this Mac shows under it with Stop")
  func person() {
    var host = HostState()
    host.viewer = "Office"
    host.viewerMayControl = true
    let person = state(host: host).sidebar.thisMac.person
    #expect(person?.name == "Office")
    #expect(person?.stop == MenuWords.stop)
  }

  @Test("a shared Mac says what it needs, Screen Recording first, with Allow…, and one not shared needs nothing")
  func needsPermission() {
    let needs = { (sharing: Bool, off: Set<Permission>) in
      let on = Permission.allCases.map { ($0, !off.contains($0)) }
      let permissions = Dictionary(uniqueKeysWithValues: on)
      return state(sharing: sharing, permissions: permissions).sidebar.thisMac
    }
    let both = needs(true, [.screenRecording, .accessibility])
    #expect(both.callouts.map(\.title) == [MainWords.screenRecordingOff])
    let accessibility = needs(true, [.accessibility])
    #expect(accessibility.line == MainWords.thisMacShared)
    #expect(accessibility.callouts.map(\.title) == [MainWords.accessibilityOff(SettingsWords.accessibility)])
    #expect(accessibility.callouts.first?.actions.map(\.event) == [.allow(Permission.accessibility.rawValue)])
    #expect(needs(true, []).callouts.isEmpty)
    let off = needs(false, [.screenRecording, .accessibility])
    #expect(off.line == MacWords.sharingOff)
    #expect(off.callouts.isEmpty)
  }

  @Test("Screen Recording asked for and still off says to reopen, beside Allow…, and only that Echo is once it does")
  func offersReopen() {
    let off: [Permission: Bool] = [.screenRecording: false, .accessibility: true]
    let needs = { (reopening: Bool) in
      state(permissions: off, asked: [.screenRecording], reopening: reopening).sidebar.thisMac.callouts.first
    }
    let asked = needs(false)
    #expect(asked?.detail == MainWords.turnOnThenReopen)
    #expect(asked?.actions.map(\.event) == [.allow(Permission.screenRecording.rawValue), .reopen])
    #expect(needs(true)?.detail == SettingsWords.reopening)
    #expect(needs(true)?.actions == [])
  }

  @Test("a picture macOS refuses though Screen Recording is on asks for Reopen, and never says Screen Recording is off")
  func refusedPicture() {
    let needs = { (reopening: Bool) in
      let shown = state(host: .using(controls: true, noPicture: true), reopening: reopening)
      return shown.sidebar.thisMac.callouts.first
    }
    let refused = needs(false)
    #expect(refused?.title == MainWords.cantBeSeen)
    #expect(refused?.actions.map(\.event) == [.reopen])
    #expect(needs(true)?.title == MainWords.cantBeSeen)
    #expect(needs(true)?.actions == [])
  }

  @Test("what this Mac needs stands over a problem of its own")
  func needsOverProblem() {
    let off: [Permission: Bool] = [.screenRecording: true, .accessibility: false]
    let callouts = state(permissions: off, problem: .pairAgain).sidebar.thisMac.callouts
    let accessibility = MainWords.accessibilityOff(SettingsWords.accessibility)
    #expect(callouts.map(\.title) == [accessibility, MenuWords.pairAgainTitle])
  }

  @Test("a problem beside the window's own Macs has no button that only brings this window up")
  func problemWithoutShowMacs() {
    let callout = state(problem: .pairAgain).sidebar.thisMac.callouts.first
    #expect(callout?.actions.map(\.event) == [.pairAgainSeen])
  }

  @Test("this Mac's switch and Show Code rest while an update hands sharing over, as the panel's switch does")
  func sharingRests() {
    var facts = facts()
    let rests = { (facts: MainFacts) in
      let shown = MainPresenter.state(facts, session: MainSession(sidebar: SidebarFit(hidden: false)))
      return [shown.sidebar.thisMac.canShare, pairPage(shown)?.code?.isEnabled]
    }
    #expect(rests(facts) == [true, true])
    facts.panel.canShare = false
    #expect(rests(facts) == [false, false])
  }

  @Test("the sidebar is away from a visit's first picture until the visit ends, and the card is dark only meanwhile")
  func onStage() {
    let macs = [listed("Office"), listed("Studio")]
    let connecting = state(macs: macs, visiting: "Office", visit: shown(.connecting, onStage: false))
    #expect(connecting.sidebar.mode == .shown)
    #expect(!connecting.isOnStage)
    if case .connecting = connecting.stage {
    } else {
      Issue.record("connecting doesn't show its page")
    }
    let picture = state(macs: macs, visiting: "Office", visit: shown(onStage: true))
    #expect(picture.sidebar.mode == .hidden)
    #expect(picture.isOnStage)
    #expect(picture.stage == .picture)
    #expect(picture.header.leave == ViewerWords.disconnect)
    #expect(picture.header.controls != nil)
    let ended = state(macs: macs, visit: shown(.ended(.stopped), onStage: false))
    #expect(ended.sidebar.mode == .shown)
    #expect(!ended.isOnStage)
  }

  @Test("a locked Mac keeps the sidebar away and the card dark, and keeps its Mac chosen")
  func locked() {
    var watching = picture()
    watching.locked = true
    var session = MainSession(sidebar: SidebarFit(hidden: false))
    session.chosen = .mac(choiceID: "Studio")
    let shown = state(
      macs: [listed("Office"), listed("Studio")],
      visiting: "Office",
      visit: shown(.connected(watching), onStage: true),
      session: session
    )
    #expect(shown.sidebar.mode == .hidden)
    #expect(shown.isOnStage)
    #expect(shown.sidebar.selected == .mac("Office"))
    if case .message = shown.stage {
    } else {
      Issue.record("a locked Mac shows no message")
    }
  }

  @Test("the Mac open here says what the header says, with the blue dot")
  func openHere() {
    let visit = shown(onStage: true)
    let shown = state(macs: [listed("Office")], visiting: "Office", visit: visit)
    #expect(shown.sidebar.macs.first?.detail == shown.header.status)
    #expect(shown.sidebar.macs.first?.dot == .open)
  }

  @Test("the page stays up, being opened, until connecting has lasted long enough to show")
  func quickConnect() {
    let visit = shown(.connecting, onStage: false, connectingShown: false)
    let quick = state(macs: [listed("Office")], visiting: "Office", visit: visit)
    #expect(page(quick)?.open == MacWords.open)
    #expect(page(quick)?.canOpen == false)
    #expect(quick.header == MainPresenter.noHeader)
  }

  @Test("another Mac picked while this one is on the card is asked about, and nothing is asked once it ended")
  func prompt() {
    var session = MainSession(sidebar: SidebarFit(hidden: false))
    session.switching = SwitchAsk(picked: .mac(choiceID: "Studio"), visit: 1)
    let macs = [listed("Office"), listed("Studio")]
    let asked = state(macs: macs, visiting: "Office", visit: shown(onStage: true), session: session)
    #expect(asked.prompt?.title == MainWords.leave("Office", for: "Studio"))
    let ended = state(macs: macs, visit: shown(.ended(.stopped), onStage: false), session: session)
    #expect(ended.prompt == nil)
  }

  @Test("a Mac's page and the switch prompt use the name chosen for it, which the title bar leaves to the page")
  func chosenName() {
    var looks = MacLooks()
    looks.keep(MacLook(name: "Desk"), for: "Studio")
    var session = MainSession(sidebar: SidebarFit(hidden: false))
    session.chosen = .mac(choiceID: "Studio")
    let page = state(macs: [listed("Office"), listed("Studio")], looks: looks, session: session)
    #expect(page.header == MainPresenter.noHeader)
    guard case .mac(let macPage) = page.stage else {
      Issue.record("no Mac's page")
      return
    }
    #expect(macPage.name == "Desk")
    session.switching = SwitchAsk(picked: .mac(choiceID: "Studio"), visit: 1)
    let macs = [listed("Office"), listed("Studio")]
    let asked = state(macs: macs, visiting: "Office", visit: shown(onStage: true), looks: looks, session: session)
    #expect(asked.prompt?.title == MainWords.leave("Office", for: "Desk"))
  }

  @Test("this Mac's row shows the name and icon chosen for it")
  func thisMacLook() {
    var looks = MacLooks()
    looks.thisDevice = MacLook(name: "Desk", icon: .iMac)
    let thisMac = state(looks: looks).sidebar.thisMac
    #expect(thisMac.name == "Desk")
    #expect(thisMac.symbol == MacIcon.iMac.symbol)
  }

  @Test("a question never answered stays with its visit and never comes back over a later one")
  func promptOfItsVisit() {
    var session = MainSession(sidebar: SidebarFit(hidden: false))
    session.switching = SwitchAsk(picked: .mac(choiceID: "Studio"), visit: 0)
    let macs = [listed("Office"), listed("Studio")]
    #expect(state(macs: macs, visiting: "Office", visit: shown(onStage: true), session: session).prompt == nil)
  }

  @Test("the question hides while the Mac picked is gone from the list, and shows again once it is back")
  func promptOfAListedMac() {
    var session = MainSession(sidebar: SidebarFit(hidden: false))
    session.switching = SwitchAsk(picked: .mac(choiceID: "Studio"), visit: 1)
    let visit = shown(onStage: true)
    #expect(state(macs: [listed("Office")], visiting: "Office", visit: visit, session: session).prompt == nil)
    let back = state(macs: [listed("Office"), listed("Studio")], visiting: "Office", visit: visit, session: session)
    #expect(back.prompt?.title == MainWords.leave("Office", for: "Studio"))
  }

  @Test("the Mac visited stays chosen before its picture while it is the choice, also while no row lists it")
  func visitUnlisted() {
    var session = MainSession(sidebar: SidebarFit(hidden: false))
    session.chosen = .mac(choiceID: "Office")
    let visit = shown(onStage: false)
    let unlisted = state(macs: [listed("Studio")], visiting: "Office", visit: visit, session: session)
    #expect(unlisted.sidebar.selected == .mac("Office"))
    #expect(unlisted.stage == visit.page?.1)
  }

  @Test("only the menu of the Mac whose page's button opens it says that Return does")
  func returnOpens() {
    let macs = [listed("Office"), listed("Studio")]
    #expect(state(macs: macs).sidebar.returnOpens == "Office")
    #expect(state(macs: [listed("Office", online: false)]).sidebar.returnOpens == nil)
    #expect(state(macs: macs, visiting: "Office", visit: shown(onStage: true)).sidebar.returnOpens == nil)
  }

  @Test("Open in File opens the Mac chosen, again where its visit ended, and not with none, one offline or one open")
  func menuOpens() {
    let macs = [listed("Office"), listed("Studio")]
    #expect(state(macs: macs).open == .open(id: "Office"))
    #expect(state(macs: macs, visit: shown(.ended(.stopped), onStage: false)).open == .viewer(.again))
    var pairing = MainSession(sidebar: SidebarFit(hidden: false))
    pairing.chosen = .add
    #expect(state(macs: macs, session: pairing).open == nil)
    #expect(state(macs: [listed("Office", online: false)]).open == nil)
    #expect(state(macs: macs, visiting: "Office", visit: shown(onStage: true)).open == nil)
  }

  @Test("a double-click on the Mac of a visit that ended opens it again, also where the message offers only Close")
  func pressAfterEnding() {
    let press = { (ending: ViewerEnding) in
      let ended = state(macs: [listed("Office")], visit: shown(.ended(ending), onStage: false))
      return ended.press(row: "Office")
    }
    #expect(press(.stopped) == .viewer(.again))
    #expect(press(.otherVersion(newer: true)) == .open(id: "Office"))
  }

  @Test("Pair… picked while a Mac is on the card asks to leave it, with Leave where a Mac picked has Switch")
  func pairPrompt() {
    var session = MainSession(sidebar: SidebarFit(hidden: false))
    session.switching = SwitchAsk(picked: .add, visit: 1)
    let visit = shown(onStage: true)
    let asked = state(macs: [listed("Office")], visiting: "Office", visit: visit, session: session)
    #expect(asked.prompt?.title == MainWords.leaveToPair("Office"))
    #expect(asked.prompt?.confirm == MainWords.leaveMac)
  }

  @Test("the question follows the Mac picked to another address by the key it was paired with")
  func promptOfAMovedMac() {
    let key = KeyHash.sample("Studio")
    var session = MainSession(sidebar: SidebarFit(hidden: false))
    session.switching = SwitchAsk(picked: .mac(choiceID: ListedMac.choiceID(key: key)), visit: 1)
    let moved = [listed("Office"), listed("Studio", at: "Studio-2.local", key: key)]
    let asked = state(macs: moved, visiting: "Office", visit: shown(onStage: true), session: session)
    #expect(asked.prompt?.title == MainWords.leave("Office", for: "Studio"))
  }

  @Test("the question stands before the visit's first picture once the Mac let this one in, and never before that")
  func promptBeforeThePicture() {
    var session = MainSession(sidebar: SidebarFit(hidden: false))
    session.switching = SwitchAsk(picked: .mac(choiceID: "Studio"), visit: 1)
    let macs = [listed("Office"), listed("Studio")]
    let letIn = state(macs: macs, visiting: "Office", visit: shown(onStage: false), session: session)
    #expect(letIn.prompt?.title == MainWords.leave("Office", for: "Studio"))
    let waiting = state(macs: macs, visiting: "Office", visit: shown(.connecting, onStage: false), session: session)
    #expect(waiting.prompt == nil)
  }

  @Test("the Mac open here keeps its row, its page and its dot when a look finds it at another address")
  func visitMoved() throws {
    let key = KeyHash(bytes: Data(repeating: 7, count: 32))
    let moved = listed("Office", at: "office.local", key: key)
    let before = shown(onStage: true)
    let visit = VisitShown(
      address: "office.ts.net",
      choiceID: moved.choiceID,
      serial: before.serial,
      chrome: before.chrome,
      letIn: true,
      ended: false,
      onStage: true,
      pulse: 0
    )
    let shown = state(macs: [listed("Studio"), moved], visiting: "office.ts.net", visit: visit)
    #expect(shown.sidebar.selected == .mac("office.local"))
    #expect(shown.sidebar.macs.last?.dot == .open)
    #expect(shown.stage == .picture)
    let rows = shown.sidebar.macs
    #expect(rows.map(\.detail) == [MacWords.ready, before.chrome.status])
    #expect(rows.map(\.open) == [MacWords.switchTo, MacWords.show])
    #expect(rows.map(\.hint) == [nil, nil])
    #expect(rows.map(\.isDimmed) == [false, false])
    #expect(rows.map(\.reach) == [.open, .open])
  }

  // The sidebar's rows as the visit to Office at `address`, known by `choiceID`, marks them, with the Mac chosen.
  private func marked(
    _ macs: [ListedMac],
    phase: VisitPhase? = nil,
    address: String = "office.ts.net",
    choiceID: String,
    looks: MacLooks = MacLooks()
  ) -> (selected: SidebarItem?, rows: [PanelMac]) {
    let before = shown(phase, onStage: true)
    let visit = VisitShown(
      address: address,
      choiceID: choiceID,
      serial: before.serial,
      chrome: before.chrome,
      letIn: true,
      ended: false,
      onStage: true,
      pulse: 0
    )
    let shown = state(macs: macs, visiting: address, visit: visit, looks: looks)
    return (shown.sidebar.selected, shown.sidebar.macs)
  }

  @Test("a visit marks its Mac's row when the Mac is newly paired, reconnecting, gone from the list or renamed")
  func visitMarksItsRow() throws {
    let key = KeyHash(bytes: Data(repeating: 7, count: 32))
    let paired = listed("Office", at: "office.ts.net", key: key)
    let newly = marked([listed("Studio"), paired], choiceID: "office.ts.net")
    #expect(newly.selected == .mac("office.ts.net"))
    #expect(newly.rows.map(\.dot) == [.live, .open])
    #expect(newly.rows.map(\.open) == [MacWords.switchTo, MacWords.show])
    let moved = listed("Office", at: "office.local", key: key)
    let reconnecting = marked([moved], phase: .reconnecting(picture()), choiceID: moved.choiceID)
    #expect(reconnecting.selected == .mac("office.local"))
    #expect(reconnecting.rows.map(\.detail) == [VisitShown.officeChrome(.reconnecting(picture())).status])
    #expect(reconnecting.rows.map(\.dot) == [.caution])
    #expect(reconnecting.rows.map(\.open) == [MacWords.show])
    let gone = marked([listed("Studio")], choiceID: moved.choiceID)
    #expect(gone.selected == .mac("office.ts.net"))
    #expect(gone.rows.map(\.id) == ["Studio"])
    #expect(gone.rows.map(\.dot) == [.live])
    var looks = MacLooks()
    looks.keep(MacLook(name: "Desk"), for: moved.choiceID)
    let renamed = marked([moved], choiceID: moved.choiceID, looks: looks)
    #expect(renamed.rows.map(\.name) == ["Desk"])
    #expect(renamed.rows.map(\.dot) == [.open])
    #expect(renamed.rows.map(\.hint) == [nil])
  }

  @Test("the control shortcut is hinted while the picture has the card of a Mac that lets this one control it")
  func hint() {
    var controlled = picture()
    controlled.control = .allowed
    let visit = shown(.connected(controlled), onStage: true)
    let hint = state(macs: [listed("Office")], visiting: "Office", visit: visit).hint
    #expect(hint?.words == ViewerWords.takesControl)
    #expect(hint?.keys == visit.chrome.controlNote.keys)
    let connecting = shown(.connecting, onStage: false)
    #expect(state(macs: [listed("Office")], visiting: "Office", visit: connecting).hint == nil)
  }

  // Office, opened from here at office.local and listed there.
  private var openedOffice: (mac: ListedMac, paired: [String: PairedMac]) {
    let mac = listed("Office", key: .sample("Office"))
    let paired = PairedMac(name: "Office", address: "office.local", key: .sample("Office"), mayConnectHere: false)
    return (mac, [mac.id: paired])
  }

  @Test("a Mac opened from here offers Forget… last on its page and in its row's menu, saying what follows")
  func forgetOffered() throws {
    let (mac, paired) = openedOffice
    let shown = state(macs: [mac, listed("Studio")], openedHere: paired)
    let forget = try #require(page(shown)?.forget)
    #expect(forget.title == MacWords.forgetAsking)
    #expect(forget.confirm == MacWords.forget)
    #expect(forget.question == MacWords.forgetQuestion("Office"))
    #expect(forget.detail == SettingsWords.stopOpeningDetail("Office"))
    #expect(forget.event == .forgetOpened(try #require(paired[mac.id]).rowID))
    #expect(shown.sidebar.forgets == [mac.id: forget])
  }

  @Test("forgetting a Mac let in here too says first that it still is, to control or to watch, and where to end that")
  func forgetLetInToo() throws {
    let (mac, _) = openedOffice
    for (controls, may) in [(true, "open and control"), (false, "open and watch")] {
      let paired = PairedMac(
        name: "Office",
        address: "office.local",
        key: .sample("Office"),
        mayConnectHere: true,
        mayControl: controls
      )
      let ends = "until you choose Don’t Let It Open This Mac in Settings › Devices here."
      for (sharing, lets) in [
        (true, "Office can still \(may) this Mac"),
        (false, "Whenever this Mac is shared, Office can \(may) it"),
      ] {
        let known = facts(macs: [mac], openedHere: [mac.id: paired], sharing: sharing)
        let detail = try #require(MainPresenter.forget(mac, known)).detail
        #expect(detail == "\(lets) \(ends) \(SettingsWords.stopOpeningDetail("Office"))")
      }
    }
  }

  @Test("a Mac found but never opened from here offers no Forget…, on its page or in its row's menu")
  func forgetNotOffered() {
    let shown = state(macs: [listed("Office")], unpaired: ["Office"])
    #expect(page(shown)?.forget == nil)
    #expect(shown.sidebar.forgets.isEmpty)
  }

  @Test("forgetting the Mac open here says it is left first, and forgetting it once the visit ended does not")
  func forgetOpenMac() throws {
    let (mac, paired) = openedOffice
    let open = facts(macs: [mac], openedHere: paired, visit: shown(onStage: true))
    let detail = try #require(MainPresenter.forget(mac, open)).detail
    #expect(detail == MainWords.leavesFirst("Office", then: SettingsWords.stopOpeningDetail("Office")))
    let ended = facts(macs: [mac], openedHere: paired, visit: shown(.ended(.stopped), onStage: false))
    #expect(MainPresenter.forget(mac, ended)?.detail == SettingsWords.stopOpeningDetail("Office"))
  }
}
