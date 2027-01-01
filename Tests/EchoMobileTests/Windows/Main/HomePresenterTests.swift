import EchoFront
import EchoLink
import EchoTestSupport
import EchoUI
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoMobile

@MainActor
struct HomePresenterTests {
  // Friday 4 December 2026, 22:00 UTC.
  private let now = Date(timeIntervalSince1970: 1_796_421_600)

  private var calendar: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
    calendar.locale = Locale(identifier: "en_GB")
    return calendar
  }

  // A paired Mac that answered as sharing.
  private func mac(_ name: String) -> ListedMac {
    var mac = ListedMac(
      id: "\(name).local",
      name: name,
      address: "\(name).local",
      online: nil,
      sharing: true,
      otherKey: false
    )
    mac.pairedKey = KeyHash.sample(name)
    return mac
  }

  private var studio: ListedMac { mac("Studio") }
  private var work: ListedMac { mac("Work") }
  private var desk: ListedMac { mac("Desk") }

  // Studio as this device paired with it, with these ways to it over Tailscale kept.
  private func pairedStudio(routes: [TailnetRoute] = []) -> PairedMac {
    var mac = PairedMac(name: "Studio", address: "Studio.local", key: KeyHash.sample("Studio"), mayConnectHere: false)
    mac.routes = routes
    return mac
  }

  // The home with `macs` listed, and a visit to Studio if there is one.
  private func home(
    _ macs: [ListedMac],
    visit: VisitShown? = nil,
    routes: [String: MacRoute] = [:],
    kept: [TailnetRoute] = [],
    lastOpened: [String: Date] = [:],
    hasPaired: Bool = true,
    looking: Bool = false,
    localNetworkOff: Bool = false,
    hasTunnel: Bool = true,
    read: Bool = true,
    camera: CameraAccess? = .notAsked
  ) -> HomeState {
    let live = visit?.ended == false ? visit?.row(in: macs) : nil
    let (opening, visiting) = visit?.letIn == true ? (nil, live) : (live, nil)
    var facts = PageFacts(here: .iPhone, routes: routes, lastOpened: lastOpened)
    (facts.now, facts.calendar) = (now, calendar)
    return HomePresenter.state(
      macs: MacRowPresenter.rows(macs, looks: MacLooks(), opening: opening, visiting: visiting),
      visit: visit,
      visitRow: visit?.row(in: macs),
      directory: DirectoryFacts(
        macs: macs,
        paired: hasPaired ? [pairedStudio(routes: kept)] : [],
        pages: facts,
        looks: MacLooks(),
        looking: looking,
        localNetworkOff: localNetworkOff,
        hasTunnel: hasTunnel,
        pairedRead: read
      ),
      menu: MacRowMenuState(
        openControlling: "Control",
        controllable: [],
        rename: "Rename…",
        details: "Details",
        forgets: [:]
      ),
      editor: nil,
      camera: camera
    )
  }

  private func visit(_ phase: VisitPhase) -> VisitShown {
    .studio(phase, choiceID: studio.choiceID)
  }

  @Test("a Mac open here stands in Open now and not in the list")
  func openMacIsTheCard() throws {
    let shown = home([work, studio, desk], visit: visit(.connected(.studio)))
    let card = try #require(shown.openNow)
    #expect(card.id == studio.id)
    #expect(card.name == "Studio")
    #expect(card.heading == "Open now")
    #expect(card.expands)
    #expect(card.leave == "Disconnect")
    #expect(card.leaveSpoken == "Disconnect from Studio")
    #expect(card.dot == .live)
    #expect(!shown.macs.contains { $0.id == studio.id })
  }

  @Test("a paired Mac's row goes by its key, so it is the same row as a look finds the Mac at another address")
  func sameRow() {
    var elsewhere = work
    elsewhere.id = "work.example.ts.net"
    let rows = [work, elsewhere].flatMap { home([studio, $0]).macs }
    #expect(rows.map(\.id) == [work.id, elsewhere.id])
    #expect(Set(rows.map(\.choiceID)).count == 1)
  }

  @Test("the others keep their order while a Mac is open")
  func orderKept() {
    let opened = [work.choiceID: now.addingTimeInterval(-60 * 60), desk.choiceID: now.addingTimeInterval(-120 * 60)]
    let during = home([work, studio, desk], visit: visit(.connected(.studio)), lastOpened: opened)
    #expect(during.last == nil)
    #expect(during.macs.map(\.id) == [work.id, desk.id])
  }

  @Test("beside an open visit a tap on another Mac switches to it")
  func othersSwitch() {
    let shown = home([work, studio], visit: visit(.connected(.studio)))
    #expect(shown.macs.map(\.action) == [.switchTo("Switch")])
    #expect(shown.macs.map(\.hint) == ["Switches to Work."])
    var away = work
    away.online = false
    let beside = home([away, studio], visit: visit(.connected(.studio)))
    #expect(beside.macs.map(\.action) == [.open])
  }

  @Test("a visit not let in yet says where it stands, and a tap shows it")
  func openingStaysInList() {
    let connecting = home([work, studio], visit: visit(.connecting))
    #expect(connecting.openNow == nil)
    #expect(connecting.last?.id == work.id)
    #expect(connecting.macs.map(\.summary.line) == ["Connecting…"])
    #expect(connecting.macs.map(\.action) == [.busy])
    #expect(connecting.macs[0].summary.dot == nil)
    let waiting = home([studio], visit: visit(.waiting(SampleCode.code, matched: true)))
    #expect(waiting.last?.summary.line == "Pairing")
    #expect(waiting.last?.summary.dot == .caution)
    #expect(waiting.last?.isOpening == true)
  }

  @Test("a visit that ended behind the home says how on its row, and a tap tries the Mac again")
  func endedSaysHow() {
    let shown = home([work, studio], visit: visit(.ended(.stopped)), routes: [studio.id: .network])
    #expect(shown.openNow == nil)
    #expect(shown.macs.map(\.id) == [studio.id])
    #expect(shown.macs[0].summary.line == "Ended")
    #expect(shown.macs[0].summary.dot == nil)
    #expect(shown.macs[0].action == .open)
    #expect(shown.macs[0].hint == "Opens Studio.")
  }

  @Test("once the ending is closed the row says the Mac's own state again")
  func endingClosed() {
    let shown = home([work, studio], routes: [studio.id: .network])
    #expect(shown.macs[0].summary.line == "Ready")
    #expect(shown.macs[0].summary.dot == .live)
    #expect(shown.macs[0].action == .open)
  }

  @Test("the paired Macs stand by when they were last opened here, the latest first, those never opened after")
  func latestFirst() {
    let opened = [
      desk.choiceID: now.addingTimeInterval(-3 * 3600),
      studio.choiceID: now.addingTimeInterval(-26 * 3600),
    ]
    let shown = home([work, studio, desk], lastOpened: opened)
    #expect(shown.last?.id == desk.id)
    #expect(shown.macs.map(\.id) == [studio.id, work.id])
    let never = home([work, studio, desk])
    #expect(never.last?.id == work.id)
    #expect(never.macs.map(\.id) == [studio.id, desk.id])
  }

  @Test("a Mac's state changing moves no Mac; only opening one does")
  func stateMovesNone() {
    let opened = [
      desk.choiceID: now.addingTimeInterval(-3 * 3600),
      studio.choiceID: now.addingTimeInterval(-26 * 3600),
    ]
    var away = desk
    away.sharing = false
    var offline = studio
    (offline.online, offline.sharing) = (false, nil)
    let shown = home([work, offline, away], lastOpened: opened)
    #expect(shown.last?.id == desk.id)
    #expect(shown.macs.map(\.id) == [studio.id, work.id])
  }

  @Test("a Mac says where it stands in plain words: Ready with when it was opened, or why it can't be opened")
  func stateWords() {
    var off = mac("Off")
    (off.online, off.sharing) = (true, false)
    var away = mac("Away")
    away.sharing = false
    var offline = mac("Gone")
    (offline.online, offline.sharing) = (false, nil)
    var otherKey = mac("Other")
    otherKey.otherKey = true
    let latest = mac("Latest")
    let opened = [
      latest.choiceID: now,
      studio.choiceID: now.addingTimeInterval(-2 * 3600 - 600),
      away.choiceID: now.addingTimeInterval(-72 * 3600),
      offline.choiceID: now.addingTimeInterval(-73 * 3600),
    ]
    let shown = home([latest, studio, off, away, offline, otherKey], lastOpened: opened)
    #expect(shown.last?.summary.line == "Ready · opened just now")
    #expect(
      shown.macs.map(\.summary.line) == [
        "Ready · opened 2\u{00A0}h ago", "Can’t reach · opened Tuesday", "Offline · opened Tuesday", "Sharing is off",
        "Not the device you paired",
      ]
    )
    #expect(shown.macs.map(\.summary.dot) == [.live, nil, nil, nil, .caution])
    #expect(shown.macs.map(\.summary.isDimmed) == [false, true, true, false, false])
    #expect(shown.macs.map(\.action) == [.open, .open, .open, .page, .open])
    #expect(shown.macs[0].summary.spoken == "Studio. Ready, opened 2\u{00A0}h ago.")
    #expect(shown.macs[0].info == "Details of Studio")
  }

  @Test("a Mac whose visit just now found nothing answering says so, faded, and a tap tries it again")
  func didntAnswer() {
    let opened = [work.choiceID: now.addingTimeInterval(-60)]
    let shown = home([work, studio], visit: visit(.ended(.cantReach(afterDrop: false))), lastOpened: opened)
    #expect(shown.macs.map(\.summary.line) == ["Didn’t answer"])
    #expect(shown.macs.map(\.summary.isDimmed) == [true])
    #expect(shown.macs.map(\.action) == [.open])
  }

  @Test("the card of the Mac opened last says Watch, which opens it, and VoiceOver hears which Mac")
  func lastCard() throws {
    let opened = [studio.choiceID: now.addingTimeInterval(-2 * 3600 - 600)]
    let shown = home([work, studio], lastOpened: opened)
    let card = try #require(shown.last)
    #expect(card.heading == "Last opened")
    #expect(card.summary.name == "Studio")
    #expect(card.summary.line == "Ready · opened 2\u{00A0}h ago")
    #expect(card.summary.dot == .live)
    #expect(card.button == "Watch")
    #expect(card.buttonSpoken == "Watch Studio")
    #expect(card.event == .openWatching(studio.id))
    #expect(card.trouble == nil)
    #expect(card.summary.spoken == "Studio. Ready, opened 2\u{00A0}h ago.")
    #expect(try #require(home([studio]).last).heading == nil)
  }

  @Test("the card of the Mac opened last draws it as its row would, wherever it stands")
  func lastCardAsItsRow() throws {
    var notSharing = studio
    (notSharing.online, notSharing.sharing) = (true, false)
    var away = studio
    away.sharing = false
    var offline = studio
    (offline.online, offline.sharing) = (false, nil)
    var otherKey = studio
    otherKey.otherKey = true
    var unknown = studio
    (unknown.online, unknown.sharing) = (true, nil)
    let cases: [(ListedMac, VisitShown?)] = [
      (studio, nil), (notSharing, nil), (away, nil), (offline, nil), (otherKey, nil), (unknown, nil),
      (studio, visit(.ended(.cantReach(afterDrop: false)))), (studio, visit(.connecting)),
      (studio, visit(.ended(.stopped))),
    ]
    let opened = now.addingTimeInterval(-2 * 3600 - 600)
    for (mac, visit) in cases {
      let card = try #require(home([work, mac], visit: visit, lastOpened: [mac.choiceID: opened]).last)
      let later = [mac.choiceID: opened, work.choiceID: now]
      let rows = home([work, mac], visit: visit, lastOpened: later).macs
      let row = try #require(rows.first { $0.id == mac.id })
      #expect(card.id == row.id)
      #expect(card.summary == row.summary)
    }
  }

  @Test("when the Mac opened last didn't answer, its card says what to check on it and offers Try Again")
  func lastDidntAnswer() throws {
    let opened = [studio.choiceID: now.addingTimeInterval(-3600)]
    let shown = home([work, studio], visit: visit(.ended(.cantReach(afterDrop: false))), lastOpened: opened)
    let card = try #require(shown.last)
    #expect(card.id == studio.id)
    #expect(card.summary.line == "Didn’t answer")
    #expect(card.summary.isDimmed)
    #expect(card.button == "Try Again")
    #expect(card.event == .main(.open(id: studio.id)))
    guard case .check(let heading, let checks) = card.trouble else {
      Issue.record("no checks")
      return
    }
    #expect(heading == "Check these on Studio")
    #expect(
      checks.map(\.text) == [
        "It’s awake and on power", "Sharing is on", "Tailscale is on, here too, if you’re away",
      ]
    )
    #expect(shown.macs.map(\.id) == [work.id])
  }

  @Test("with Local Network off for Echo the home says so under the card while a Mac is away, and no more")
  func localNetworkOffUnderCard() {
    var away = work
    away.sharing = false
    let said = home([studio, away], localNetworkOff: true).localNetwork
    #expect(said?.text == "Local Network is off for Echo, so it can’t find devices on this network.")
    #expect(said?.openSettings == "Open Settings")
    #expect(home([studio, away]).localNetwork == nil)
    #expect(home([studio, work], localNetworkOff: true).localNetwork == nil)
  }

  @Test("Open Settings is the blue button only while Local Network keeps the card's own Mac away")
  func localNetworkOffIsToDo() {
    var away = work
    away.sharing = false
    let other = home([studio, away], localNetworkOff: true)
    #expect(other.localNetwork?.isPrimary == false && other.last?.isPrimary == true)
    let own = home([studio], visit: visit(.ended(.cantReach(afterDrop: false))), localNetworkOff: true)
    #expect(own.localNetwork?.isPrimary == true && own.last?.isPrimary == false)
  }

  @Test("a Mac Local Network hid has nothing to check on it, and one with a way over Tailscale kept wasn't hid by it")
  func hiddenMacIsNotBlamed() throws {
    let unanswered = visit(.ended(.cantReach(afterDrop: false)))
    let hidden = home([studio], visit: unanswered, localNetworkOff: true)
    #expect(hidden.localNetwork != nil)
    #expect(hidden.last?.trouble == nil)
    #expect(hidden.last?.button == "Try Again")
    let route = try #require(TailnetRoute(.ipv4, bytes: [100, 101, 102, 103]))
    let routed = home([studio], visit: unanswered, kept: [route], localNetworkOff: true)
    #expect(routed.localNetwork == nil)
    #expect(routed.last?.trouble != nil)
    let tailscaleOff = visit(.ended(.tailscaleOff))
    let noTunnel = home([studio], visit: tailscaleOff, kept: [route], localNetworkOff: true, hasTunnel: false)
    #expect(noTunnel.localNetwork != nil)
    #expect(noTunnel.last?.trouble != nil)
  }

  @Test("the card of a Mac there but not sharing says to turn sharing on, with Try Again")
  func lastNotSharing() throws {
    var off = studio
    (off.online, off.sharing) = (true, false)
    let card = try #require(home([off]).last)
    #expect(card.summary.line == "Sharing is off")
    #expect(card.trouble == .tell("On Studio, turn on sharing in Echo’s menu, then try again."))
    #expect(card.button == "Try Again")
  }

  @Test("with one paired Mac its card stands alone, with no heading over other Macs")
  func noHeadings() {
    let shown = home([studio])
    #expect(shown.openNow == nil)
    #expect(shown.last?.id == studio.id)
    #expect(shown.macs.isEmpty)
    #expect(shown.heading == nil)
  }

  @Test("Other Devices has its heading only after a card")
  func otherMacsUnderCard() {
    #expect(home([work, studio], visit: visit(.connected(.studio))).heading == "Other Devices")
    #expect(home([work, studio]).heading == "Other Devices")
    #expect(home([studio], visit: visit(.connected(.studio))).heading == nil)
  }

  @Test("the only Mac, open, leaves the list empty with no heading")
  func onlyMacOpen() {
    let shown = home([studio], visit: visit(.connected(.studio)))
    #expect(shown.openNow != nil)
    #expect(shown.last == nil)
    #expect(shown.macs.isEmpty)
    #expect(shown.heading == nil)
    #expect(shown.empty == nil)
  }

  @Test("with no Macs and the list read, the home says what to do there, then Scan Code with Add a Device under it")
  func noMacs() throws {
    let shown = home([], hasPaired: false)
    let empty = try #require(shown.empty)
    #expect(empty.title == "Add your first device")
    #expect(empty.detail == "Pair once, then see and use it from this iPhone.")
    #expect(
      empty.steps.map { String($0.characters) } == [
        "On the device you want to see, get Echo at echotail.net.",
        "Open Echo’s menu in the menu bar and turn on sharing.",
        "Choose Pair iPhone or iPad, then scan the code it shows.",
      ]
    )
    #expect(shown.add == HomeAction(title: "Scan Code", symbol: "qrcode.viewfinder", event: .scan(.open)))
    #expect(shown.addLabelled)
    #expect(empty.link == URL(string: "https://echotail.net"))
    #expect(empty.other?.title == "Other Ways to Add a Device")
    #expect(empty.other?.event == .scan(.otherWays))
    #expect(shown.looking == nil)
  }

  @Test(
    "with no Macs, step 3, the words of the button at the foot and the other ways follow whether the camera can scan"
  )
  func noMacsByCamera() throws {
    let scan = "Choose Pair iPhone or iPad, then scan the code it shows."
    let here = "Back here, pair it from the devices Echo finds, or type its Tailscale name."
    let cameras: [(CameraAccess?, String, String, String?)] = [
      (.notAsked, scan, "Scan Code", "Other Ways to Add a Device"),
      (.allowed, scan, "Scan Code", "Other Ways to Add a Device"),
      (.denied, here, "Add a Device", nil),
      (.restricted, here, "Add a Device", nil),
      (.unavailable, here, "Add a Device", nil),
      (nil, here, "Add a Device", nil),
    ]
    for (camera, step, title, other) in cameras {
      let shown = home([], hasPaired: false, camera: camera)
      let empty = try #require(shown.empty)
      #expect(String(empty.steps[2].characters) == step)
      #expect(shown.add?.title == title)
      #expect(shown.addLabelled)
      #expect(empty.other?.title == other)
    }
    #expect(home([], hasPaired: false, camera: nil).empty?.note == nil)
  }

  @Test("add a Mac floats at the list's foot with the scan symbol and opens the sheet for adding a Mac, camera or none")
  func addFloats() throws {
    for camera: CameraAccess? in [.notAsked, .allowed, .denied, .restricted, .unavailable, nil] {
      let shown = home([studio], camera: camera)
      let add = try #require(shown.add)
      #expect(add == HomeAction(title: "Add a Device", symbol: "qrcode.viewfinder", event: .scan(.open)))
      #expect(!shown.addLabelled)
    }
    #expect(home([], looking: true).add != nil)
    #expect(home([], looking: true).addLabelled == home([], looking: false).addLabelled)
    #expect(home([], read: false).add == nil)
  }

  @Test("no button of the home that adds a Mac shows a plus")
  func noPlus() throws {
    for camera: CameraAccess? in [.notAsked, .denied, nil] {
      let shown = home([], hasPaired: false, camera: camera)
      let empty = try #require(shown.empty)
      let actions = [home([studio], camera: camera).add, shown.add, empty.other].compactMap(\.self)
      #expect(!actions.isEmpty)
      #expect(actions.allSatisfy { $0.symbol != "plus" })
    }
  }

  @Test("with no Macs once the camera can't scan, the home says why, with Open Settings only where the person said no")
  func noMacsCameraNote() throws {
    let cameras: [(CameraAccess, String, String?)] = [
      (.denied, "Echo can’t use the camera. Turn on Camera for Echo in Settings.", "Open Settings"),
      (.restricted, "The camera is off on this iPhone.", nil),
      (.unavailable, "The camera can’t scan right now.", nil),
    ]
    for (camera, note, openSettings) in cameras {
      let empty = try #require(home([], hasPaired: false, camera: camera).empty)
      #expect(empty.note == note)
      #expect(empty.openSettings == openSettings)
      #expect(home([], hasPaired: false, camera: camera).add?.event == .scan(.open))
    }
    #expect(home([], hasPaired: false, camera: .allowed).empty?.note == nil)
  }

  @Test("with no Macs and Local Network off for Echo, the home says so with what to do, also while it looks")
  func noMacsLocalNetworkOff() {
    for looking in [false, true] {
      let shown = home([], hasPaired: false, looking: looking, localNetworkOff: true)
      #expect(shown.empty?.localNetwork?.text == MobileWords.localNetworkOff)
      #expect(shown.localNetwork == nil)
    }
    #expect(home([], hasPaired: false).empty?.localNetwork == nil)
  }

  @Test("until the paired Macs are read the home shows neither Macs nor that there are none")
  func nothingUntilRead() {
    for looking in [false, true] {
      let shown = home([], hasPaired: false, looking: looking, read: false)
      #expect(shown.macs.isEmpty)
      #expect(shown.empty == nil)
      #expect(shown.looking == nil)
      #expect(shown.title == "Echo")
    }
  }

  @Test("a look under way with no Mac listed says it is looking under what to do on the Mac, which stays as it ends")
  func looking() {
    let shown = home([], hasPaired: false, looking: true)
    let ended = home([], hasPaired: false, looking: false)
    #expect(shown.looking == "Looking for your devices…")
    #expect(shown.empty != nil)
    #expect(shown.empty == ended.empty)
    #expect(shown.addLabelled == ended.addLabelled)
    #expect(ended.looking == nil)
    #expect(home([studio], looking: true).looking == nil)
  }

  @Test("a Mac found nearby goes under Nearby, saying Not paired, a tap pairing it, and moves no paired Mac")
  func foundNearby() {
    var found = mac("Garage")
    found.pairedKey = nil
    let before = home([work, studio])
    let after = home([work, studio, found])
    #expect(after.last?.id == before.last?.id)
    #expect(after.macs.map(\.id) == before.macs.map(\.id))
    #expect(after.nearbyHeading == "Nearby")
    #expect(after.nearby.map(\.id) == [found.id])
    #expect(after.nearby.map(\.summary.line) == ["Not paired"])
    #expect(after.nearby.map(\.action) == [.pair("Pair", opens: true)])
    #expect(before.nearbyHeading == nil)
  }

  @Test("before the first pairing the steps stay, over the Macs found nearby, whose tap shows the page")
  func foundBeforeFirstPairing() {
    var found = studio
    found.pairedKey = nil
    let shown = home([found], hasPaired: false)
    #expect(shown.empty != nil)
    #expect(shown.last == nil)
    #expect(shown.nearby.map(\.action) == [.pair("Pair", opens: false)])
    #expect(shown.addLabelled)
  }

  @Test("a Mac found nearby before the first pairing is the one thing to do, Scan Code quiet and the steps after it")
  func foundLeads() {
    var found = studio
    found.pairedKey = nil
    let first = home([found], hasPaired: false)
    #expect(first.nearby.map(\.isPrimary) == [true])
    #expect(first.add?.isPrimary == false)
    #expect(first.empty?.stepsHeading == "Not here?")
    let none = home([], hasPaired: false)
    #expect(none.add?.isPrimary == true)
    #expect(none.empty?.stepsHeading == nil)
    let later = home([work, found])
    #expect(later.nearby.map(\.isPrimary) == [false])
    #expect(later.add?.isPrimary == true)
  }

  @Test("a Mac nearby that nobody answered at leaves Scan Code the thing to do, or another Mac found")
  func silentDoesNotLead() {
    var silent = mac("Garage")
    silent.pairedKey = nil
    silent.online = nil
    silent.sharing = false
    let alone = home([silent], hasPaired: false)
    #expect(alone.nearby.map(\.isPrimary) == [false])
    #expect(alone.add?.isPrimary == true)
    #expect(alone.empty?.stepsHeading == nil)
    var found = studio
    found.pairedKey = nil
    let both = home([silent, found], hasPaired: false)
    #expect(both.nearby.map(\.isPrimary) == [false, true])
    #expect(both.add?.isPrimary == false)
  }

  @Test("a visit no look lists still has its card")
  func unlistedHasCard() throws {
    let shown = home([work], visit: visit(.connected(.studio)))
    let card = try #require(shown.openNow)
    #expect(card.id == "Studio.local")
    #expect(card.name == "Studio")
    #expect(shown.macs.map(\.id) == [work.id])
    #expect(shown.heading == "Other Devices")
  }

  @Test("a Mac's line says nothing of how it is reached, which its page says")
  func noRouteInLine() {
    let shown = home([work, studio], routes: [work.id: .tailnet, studio.id: .network])
    #expect(shown.last?.summary.line == "Ready")
    #expect(shown.macs.map(\.summary.line) == ["Ready"])
    #expect(shown.macs.map(\.summary.spoken) == ["Studio. Ready."])
  }

  @Test("a Mac away and never opened says only that it can't be reached")
  func cantReachAlone() {
    var away = studio
    away.sharing = false
    let shown = home([work, away])
    #expect(shown.macs.map(\.summary.line) == ["Can’t reach"])
  }

  @Test("the open visit says where it stands, then how it is reached")
  func cardLine() throws {
    let shown = home([studio], visit: visit(.connected(.studio)), routes: [studio.id: .network])
    let card = try #require(shown.openNow)
    #expect(card.line == "Watching · this network")
    #expect(card.status == "Watching")
    #expect(card.spoken == "Studio. Watching, on this network.")
    #expect(card.hint == "Shows Studio.")
    #expect(!card.isDimmed)
  }

  @Test("a visit that reconnects says only that, and its card is dimmed, its last picture still in its place")
  func cardReconnecting() throws {
    let shown = home([studio], visit: visit(.reconnecting(.studio)), routes: [studio.id: .network])
    let card = try #require(shown.openNow)
    #expect(card.line == "Reconnecting…")
    #expect(card.isDimmed)
    #expect(card.showsPicture)
  }

  @Test("the card shows the visit's picture while it has one, and the Mac's icon alone under a message")
  func cardPicture() throws {
    let watching = home([studio], visit: visit(.connected(.studio)))
    #expect(try #require(watching.openNow).showsPicture)
    var locked = Watching.studio
    locked.locked = true
    let underMessage = home([studio], visit: visit(.connected(locked)))
    #expect(try #require(underMessage.openNow).showsPicture == false)
    var first = Watching.studio
    first.pictureShown = false
    let beforeFirst = home([studio], visit: visit(.connected(first)))
    #expect(try #require(beforeFirst.openNow).showsPicture == false)
  }
}
