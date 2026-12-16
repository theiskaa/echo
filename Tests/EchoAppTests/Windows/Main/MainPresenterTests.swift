import EchoFront
import EchoHost
import EchoLink
import EchoTestSupport
import EchoUI
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoApp
@testable import EchoFront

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
        problem: nil,
        looking: looking,
        visiting: visiting,
        looks: looks,
        now: .now
      )
    )
    return MainFacts(
      panel: panel,
      macs: macs,
      pages: PageFacts(here: .mac, unpaired: unpaired, routes: routes, openedHere: openedHere),
      name: looks.thisDevice.shownName(own: "MacBook Pro"),
      icon: looks.thisDevice.shownIcon(own: "MacBook Pro"),
      looks: looks,
      canLook: true,
      looking: looking,
      permissions: permissions,
      opening: opening,
      visiting: visiting,
      visit: visit
    )
  }

  private func chrome(_ phase: VisitPhase, mode: ViewerMode = .watching) -> ViewerChromeState {
    ViewerPresenter.chrome(
      ChromeFacts(
        macs: VisitMacs(own: "isswork", id: "", thisDevice: "MacBook Pro", looks: MacLooks(), here: .mac),
        phase: phase,
        mode: mode,
        scale: .fit,
        showsStats: false,
        connectingShown: true,
        reconnectingShown: false,
        stillWaiting: false,
        passingNote: nil,
        pairAgainFailed: nil,
        routed: false,
        keys: ControlShortcut.standard.shown,
        keysCapped: ControlShortcut.standard.capped
      )
    )
  }

  private func picture() -> Watching {
    var watching = Watching(name: "isswork")
    watching.display = DisplayInfo(
      id: 1,
      name: "D",
      pixelWidth: 3024,
      pixelHeight: 1964,
      pointWidth: 1512,
      pointHeight: 982
    )
    watching.pictureShown = true
    return watching
  }

  private func shown(_ phase: VisitPhase? = nil, onStage: Bool, connectingShown: Bool = true) -> VisitShown {
    var chrome = chrome(phase ?? .connected(picture()))
    if !connectingShown, case .connecting = phase {
      chrome.message = nil
    }
    var ended = false
    if case .ended = phase {
      ended = true
    }
    return VisitShown(
      address: "isswork",
      choiceID: "isswork",
      serial: 1,
      chrome: chrome,
      letIn: phase == nil || ended,
      ended: ended,
      onStage: onStage,
      pulse: 0
    )
  }

  @Test("the picture's room stays the same as the sidebar shows over the card, so the picture never restarts")
  func pictureRoom() {
    var session = MainSession(sidebar: SidebarFit(hidden: false))
    session.size = CGSize(width: 1120, height: 728)
    let beside = state(session: session)
    session.sidebar = SidebarFit(hidden: false, hasRoom: false, overlay: true)
    #expect(state(session: session).pictureRoom == beside.pictureRoom)
  }

  @Test("in full screen the full-screen button says it leaves full screen, with the symbol that does")
  func fullScreen() {
    var session = MainSession(sidebar: SidebarFit(hidden: false))
    let windowed = state(macs: [listed("isswork")], visiting: "isswork", visit: shown(onStage: true), session: session)
    _ = session.fullScreen.enter(from: .zero, within: nil, screen: 1, barStays: false)
    session.fullScreen.land(isFullScreen: true, band: .zero)
    let full = state(macs: [listed("isswork")], visiting: "isswork", visit: shown(onStage: true), session: session)
    #expect(windowed.header.controls?.fullScreen == ViewerWords.fullScreen)
    #expect(full.header.controls?.fullScreen == ViewerWords.exitFullScreen)
    #expect(full.header.controls?.fullScreenSymbol != windowed.header.controls?.fullScreenSymbol)
  }

  @Test("the Mac being opened keeps its page, with Open greyed out until connecting shows")
  func opening() {
    let shown = state(macs: [listed("isswork")], opening: "isswork")
    #expect(page(shown)?.canOpen == false)
    #expect(shown.header.status == MacWords.connecting)
  }

  @Test("the Mac open here says Show, and its header says it is open here")
  func visiting() {
    let shown = state(macs: [listed("isswork")], visiting: "isswork")
    #expect(page(shown)?.open == MacWords.show("isswork"))
    #expect(page(shown)?.canOpen == true)
    #expect(shown.header.status == MacWords.openHere)
    #expect(shown.header.dot == .acting)
  }

  @Test("while another Mac is open here, a Mac's page says Switch, as its row does")
  func switching() {
    let shown = state(macs: [listed("isswork"), listed("Studio")], visiting: "Studio")
    #expect(page(shown)?.open == MacWords.switchTo)
    #expect(shown.sidebar.macs.first?.open == MacWords.switchTo)
  }

  @Test("a Mac not yet paired says opening it asks")
  func notPaired() {
    let shown = state(macs: [listed("isswork")], unpaired: ["isswork"])
    guard case .mac(let page) = shown.stage else {
      Issue.record("no Mac's page")
      return
    }
    #expect(page.canOpen)
    #expect(page.badge?.tone == .ready)
    #expect(page.note == MacWords.asksToAllow("isswork", here: .mac))
    #expect(shown.header.name == "isswork")
    #expect(shown.header.dot == .live)
  }

  @Test("a Mac not yet paired found on Tailscale says Allow is clicked there, as it may be far from this one")
  func notPairedOnTailscale() {
    let shown = state(macs: [listed("isswork")], unpaired: ["isswork"], routes: ["isswork": .tailnet])
    guard case .mac(let page) = shown.stage else {
      Issue.record("no Mac's page")
      return
    }
    #expect(page.canOpen)
    #expect(page.note == "Opening it asks isswork to allow this Mac. Click Allow on isswork when you're there.")
  }

  @Test("with no Macs the card says what to do on the other Mac, and Look Again waits while a look runs")
  func noMacs() {
    let whileLooking = state(looking: true)
    if case .empty(let looking) = whileLooking.stage {
      #expect(looking.lookAgain == nil)
    } else {
      Issue.record("no empty page while looking")
    }
    let empty = state()
    guard case .empty(let page) = empty.stage else {
      Issue.record("no empty page")
      return
    }
    #expect(page.title == MenuWords.noMacsTitle)
    #expect(page.detail == MainWords.noMacsDetail)
    #expect(page.lookAgain == MacWords.lookAgain)
    #expect(empty.sidebar.selected == nil)
  }

  @Test("someone using this Mac shows under it with Stop")
  func person() {
    var host = HostState()
    host.viewer = "isswork"
    host.viewerMayControl = true
    let person = state(host: host).sidebar.thisMac.person
    #expect(person?.name == "isswork")
    #expect(person?.stop == MenuWords.stop)
  }

  @Test("this Mac says what it needs while Screen Recording is off, and only while it is shared")
  func needsScreenRecording() {
    let off: [Permission: Bool] = [.screenRecording: false, .accessibility: true]
    let shared = state(permissions: off).sidebar.thisMac
    #expect(shared.line == MainWords.needsScreenRecording)
    #expect(shared.needsFix)
    let notShared = state(sharing: false, permissions: off).sidebar.thisMac
    #expect(notShared.line == MainWords.thisMacNotShared)
    #expect(!notShared.needsFix)
  }

  @Test("the sidebar is away from a visit's first picture until the visit ends, and the card is dark only meanwhile")
  func onStage() {
    let macs = [listed("isswork"), listed("Studio")]
    let connecting = state(macs: macs, visiting: "isswork", visit: shown(.connecting, onStage: false))
    #expect(connecting.sidebar.mode == .shown)
    #expect(!connecting.isOnStage)
    if case .connecting = connecting.stage {
    } else {
      Issue.record("connecting doesn't show its page")
    }
    let picture = state(macs: macs, visiting: "isswork", visit: shown(onStage: true))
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
      macs: [listed("isswork"), listed("Studio")],
      visiting: "isswork",
      visit: shown(.connected(watching), onStage: true),
      session: session
    )
    #expect(shown.sidebar.mode == .hidden)
    #expect(shown.isOnStage)
    #expect(shown.sidebar.selected == .mac("isswork"))
    if case .message = shown.stage {
    } else {
      Issue.record("a locked Mac shows no message")
    }
  }

  @Test("the Mac open here says what the header says, with the blue dot")
  func openHere() {
    let visit = shown(onStage: true)
    let shown = state(macs: [listed("isswork")], visiting: "isswork", visit: visit)
    #expect(shown.sidebar.macs.first?.detail == shown.header.status)
    #expect(shown.sidebar.macs.first?.dot == .open)
  }

  @Test("the page stays up, being opened, until connecting has lasted long enough to show")
  func quickConnect() {
    let visit = shown(.connecting, onStage: false, connectingShown: false)
    let quick = state(macs: [listed("isswork")], visiting: "isswork", visit: visit)
    #expect(page(quick)?.canOpen == false)
    #expect(quick.header.status == quick.sidebar.macs.first?.detail)
  }

  @Test("another Mac picked while this one is on the card is asked about, and nothing is asked once it ended")
  func prompt() {
    var session = MainSession(sidebar: SidebarFit(hidden: false))
    session.switching = SwitchAsk(choiceID: "Studio", visit: 1)
    let macs = [listed("isswork"), listed("Studio")]
    let asked = state(macs: macs, visiting: "isswork", visit: shown(onStage: true), session: session)
    #expect(asked.prompt?.title == MainWords.leave("isswork", for: "Studio"))
    let ended = state(macs: macs, visit: shown(.ended(.stopped), onStage: false), session: session)
    #expect(ended.prompt == nil)
  }

  @Test("a Mac's page, its header and its Open button, and the switch prompt, use the name chosen for it")
  func chosenName() {
    var looks = MacLooks()
    looks.keep(MacLook(name: "Desk"), for: "Studio")
    var session = MainSession(sidebar: SidebarFit(hidden: false))
    session.chosen = .mac(choiceID: "Studio")
    let page = state(macs: [listed("isswork"), listed("Studio")], looks: looks, session: session)
    #expect(page.header.name == "Desk")
    guard case .mac(let macPage) = page.stage else {
      Issue.record("no Mac's page")
      return
    }
    #expect(macPage.name == "Desk")
    #expect(macPage.open == MacWords.open("Desk"))
    session.switching = SwitchAsk(choiceID: "Studio", visit: 1)
    let macs = [listed("isswork"), listed("Studio")]
    let asked = state(macs: macs, visiting: "isswork", visit: shown(onStage: true), looks: looks, session: session)
    #expect(asked.prompt?.title == MainWords.leave("isswork", for: "Desk"))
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
    session.switching = SwitchAsk(choiceID: "Studio", visit: 0)
    let macs = [listed("isswork"), listed("Studio")]
    #expect(state(macs: macs, visiting: "isswork", visit: shown(onStage: true), session: session).prompt == nil)
  }

  @Test("the Mac open here keeps its row, its page and its dot when a look finds it at another address")
  func visitMoved() throws {
    let key = KeyHash(bytes: Data(repeating: 7, count: 32))
    let moved = listed("isswork", at: "isswork.local", key: key)
    let before = shown(onStage: true)
    let visit = VisitShown(
      address: "isswork.ts.net",
      choiceID: moved.choiceID,
      serial: before.serial,
      chrome: before.chrome,
      letIn: true,
      ended: false,
      onStage: true,
      pulse: 0
    )
    let shown = state(macs: [listed("Studio"), moved], visiting: "isswork.ts.net", visit: visit)
    #expect(shown.sidebar.selected == .mac("isswork.local"))
    #expect(shown.sidebar.macs.last?.dot == .open)
    #expect(shown.stage == .picture)
    let rows = shown.sidebar.macs
    #expect(rows.map(\.detail) == [MacWords.sharing, before.chrome.status])
    #expect(rows.map(\.open) == [MacWords.switchTo, MacWords.switchTo])
    #expect(rows.map(\.hint) == [nil, nil])
    #expect(rows.map(\.isDimmed) == [false, false])
    #expect(rows.map(\.reach) == [.open, .open])
  }

  // The sidebar's rows as the visit to isswork at `address`, known by `choiceID`, marks them, with the Mac chosen.
  private func marked(
    _ macs: [ListedMac],
    phase: VisitPhase? = nil,
    address: String = "isswork.ts.net",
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
    let paired = listed("isswork", at: "isswork.ts.net", key: key)
    let newly = marked([listed("Studio"), paired], choiceID: "isswork.ts.net")
    #expect(newly.selected == .mac("isswork.ts.net"))
    #expect(newly.rows.map(\.dot) == [.live, .open])
    #expect(newly.rows.map(\.open) == [MacWords.switchTo, MacWords.show])
    let moved = listed("isswork", at: "isswork.local", key: key)
    let reconnecting = marked([moved], phase: .reconnecting(picture()), choiceID: moved.choiceID)
    #expect(reconnecting.selected == .mac("isswork.local"))
    #expect(reconnecting.rows.map(\.detail) == [chrome(.reconnecting(picture())).status])
    #expect(reconnecting.rows.map(\.dot) == [.caution])
    #expect(reconnecting.rows.map(\.open) == [MacWords.switchTo])
    let gone = marked([listed("Studio")], choiceID: moved.choiceID)
    #expect(gone.selected == .mac("isswork.ts.net"))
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
    let hint = state(macs: [listed("isswork")], visiting: "isswork", visit: visit).hint
    #expect(hint?.words == ViewerWords.takesControl)
    #expect(hint?.keys == visit.chrome.controlNote.keys)
    let connecting = shown(.connecting, onStage: false)
    #expect(state(macs: [listed("isswork")], visiting: "isswork", visit: connecting).hint == nil)
  }

  // isswork, opened from here at isswork.local and listed there.
  private var openedIsswork: (mac: ListedMac, paired: [String: PairedMac]) {
    let mac = listed("isswork", key: .sample("isswork"))
    let paired = PairedMac(name: "isswork", address: "isswork.local", key: .sample("isswork"), mayConnectHere: false)
    return (mac, [mac.id: paired])
  }

  // The open Mac's page as its row is chosen with the picture away, as the still shows on it.
  private func openPage(_ facts: MainFacts) -> MacPageState? {
    guard case .mac(let page) = MainPresenter.page(.mac("isswork"), facts, editor: nil).1 else {
      return nil
    }
    return page
  }

  @Test("a Mac opened from here offers Forget… last on its page and in its row's menu, asking with Settings' words")
  func forgetOffered() throws {
    let (mac, paired) = openedIsswork
    let shown = state(macs: [mac, listed("Studio")], openedHere: paired)
    let forget = try #require(page(shown)?.forget)
    #expect(forget.title == MacWords.forgetAsking)
    #expect(forget.confirm == MacWords.forget)
    #expect(forget.mac.forgetQuestion == MacWords.forgetQuestion("isswork"))
    #expect(forget.mac.forgetDetail == SettingsWords.forgetOpenedDetail)
    #expect(forget.mac.forgetEvent == .forgetOpened(try #require(paired[mac.id]).rowID))
    #expect(shown.sidebar.forgets == [mac.id: forget])
  }

  @Test("a Mac found but never opened from here offers no Forget…, on its page or in its row's menu")
  func forgetNotOffered() {
    let shown = state(macs: [listed("isswork")], unpaired: ["isswork"])
    #expect(page(shown)?.forget == nil)
    #expect(shown.sidebar.forgets.isEmpty)
  }

  @Test("forgetting the Mac open here says it is left first, and forgetting it once the visit ended does not")
  func forgetOpenMac() throws {
    let (mac, paired) = openedIsswork
    let open = facts(macs: [mac], openedHere: paired, visit: shown(onStage: true))
    let detail = try #require(MainPresenter.forget(mac, open)).mac.forgetDetail
    #expect(detail == MainWords.leavesFirst("isswork", then: SettingsWords.forgetOpenedDetail))
    let ended = facts(macs: [mac], openedHere: paired, visit: shown(.ended(.stopped), onStage: false))
    #expect(MainPresenter.forget(mac, ended)?.mac.forgetDetail == SettingsWords.forgetOpenedDetail)
  }

  @Test("the open Mac's page shows the still while its visit has a picture, and no other page ever does")
  func showsStill() throws {
    let (mac, paired) = openedIsswork
    let macs = [mac, listed("Studio")]
    let open = facts(macs: macs, openedHere: paired, visiting: "isswork", visit: shown(onStage: false))
    #expect(openPage(open)?.showsStill == true)
    guard case .mac(let other) = MainPresenter.page(.mac("Studio"), open, editor: nil).1 else {
      Issue.record("Studio's page is not shown")
      return
    }
    #expect(!other.showsStill)
    let connecting = facts(macs: macs, openedHere: paired, visit: shown(.connecting, onStage: false))
    #expect(openPage(connecting)?.showsStill == false)
    let ended = facts(macs: macs, openedHere: paired, visit: shown(.ended(.stopped), onStage: false))
    #expect(openPage(ended)?.showsStill == false)
  }

  // The window on the open Mac's page, its still showing.
  private var stillShowing: MainState {
    let (mac, paired) = openedIsswork
    let facts = facts(macs: [mac], openedHere: paired, visiting: "isswork", visit: shown(onStage: false))
    var state = MainPresenter.state(facts, session: MainSession(sidebar: SidebarFit(hidden: false)))
    if let page = openPage(facts) {
      state.stage = .mac(page)
    }
    return state
  }

  @Test("the still is made each second while its page and the window show, three times slower while saving energy")
  func stillBeat() {
    let visit = shown(onStage: false)
    #expect(MainPresenter.still(stillShowing, visit: visit, isVisible: true) == .fresh(every: HomeLive.beat))
    var saving = visit
    saving.chrome.saving = SavingMarkState(symbol: "leaf.fill", tone: .chosen, label: "", value: "", hint: "")
    #expect(MainPresenter.still(stillShowing, visit: saving, isVisible: true) == .fresh(every: HomeLive.savingBeat))
  }

  @Test("the last still is kept, none made, while the window is out of sight, asks, or shows the picture instead")
  func stillHeld() {
    let visit = shown(onStage: false)
    #expect(MainPresenter.still(stillShowing, visit: visit, isVisible: false) == .held)
    var asking = stillShowing
    asking.prompt = SwitchPromptState(title: "Leave isswork for Studio?", line: "", stay: "Stay", confirm: "Switch")
    #expect(MainPresenter.still(asking, visit: visit, isVisible: true) == .held)
    let onStage = shown(onStage: true)
    let picture = state(macs: [listed("isswork")], visit: onStage)
    #expect(MainPresenter.still(picture, visit: onStage, isVisible: true) == .held)
  }

  @Test("no still is kept once the visit ended, or with no visit")
  func stillGone() {
    let ended = shown(.ended(.stopped), onStage: false)
    #expect(MainPresenter.still(stillShowing, visit: ended, isVisible: true) == .gone)
    #expect(MainPresenter.still(stillShowing, visit: nil, isVisible: true) == .gone)
  }
}
