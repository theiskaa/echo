import EchoFront
import EchoLink
import EchoTestSupport
import EchoUI
import EchoViewer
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

  // The home with `macs` listed, and a visit to Studio if there is one.
  private func home(
    _ macs: [ListedMac],
    visit: VisitShown? = nil,
    routes: [String: MacRoute] = [:],
    lastOpened: [String: Date] = [:],
    hasPaired: Bool = true,
    looking: Bool = false,
    read: Bool = true,
    camera: CameraAccess? = .notAsked
  ) -> HomeState {
    let live = visit?.ended == false ? visit?.row(in: macs) : nil
    let (opening, visiting) = visit?.letIn == true ? (nil, live) : (live, nil)
    var facts = PageFacts(here: .iPhone, routes: routes, lastOpened: lastOpened)
    (facts.now, facts.calendar) = (now, calendar)
    return HomePresenter.state(
      macs: macs,
      rows: macs.map { MacRowPresenter.row($0, look: MacLook(), opening: opening, visiting: visiting) },
      visit: visit,
      facts: facts,
      hasPaired: hasPaired,
      looking: looking,
      read: read,
      menu: MacRowMenuState(rename: "Rename…", details: "Details", forget: "Forget", macs: [:]),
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
    #expect(card.show == "Show")
    #expect(!shown.macs.contains { $0.id == studio.id })
  }

  @Test("the others keep their order while a Mac is open")
  func orderKept() {
    let before = home([work, studio, desk])
    let during = home([work, studio, desk], visit: visit(.connected(.studio)))
    #expect(before.macs.map(\.id) == [work.id, studio.id, desk.id])
    #expect(during.macs.map(\.id) == [work.id, desk.id])
  }

  @Test("the others say Switch beside an open visit")
  func othersSwitch() {
    let shown = home([work, studio], visit: visit(.connected(.studio)))
    #expect(shown.macs.map(\.action) == [.open("Switch")])
    #expect(shown.macs.map(\.hint) == ["Switches to Work."])
  }

  @Test("a visit not let in yet stays in the list and says where it stands")
  func openingStaysInList() {
    let connecting = home([work, studio], visit: visit(.connecting))
    #expect(connecting.openNow == nil)
    #expect(connecting.heading == nil)
    #expect(connecting.macs.map(\.line) == ["Sharing", "Connecting…"])
    #expect(connecting.macs.map(\.action) == [.open("Open"), .busy])
    #expect(connecting.macs[1].dot == nil)
    let waiting = home([studio], visit: visit(.waiting(SampleCode.code, matched: true)))
    #expect(waiting.macs.map(\.line) == ["Waiting for approval"])
  }

  @Test("a visit that ended behind the home says how on its row, and leads to its ending")
  func endedSaysHow() {
    let shown = home([work, studio], visit: visit(.ended(.stopped)), routes: [studio.id: .network])
    #expect(shown.openNow == nil)
    #expect(shown.macs.map(\.id) == [work.id, studio.id])
    #expect(shown.macs[1].line == "Ended")
    #expect(shown.macs[1].dot == nil)
    #expect(shown.macs[1].action == .page)
    #expect(shown.macs[1].hint == "Shows where it stands.")
  }

  @Test("once the ending is closed the row says the Mac's own state again")
  func endingClosed() {
    let shown = home([work, studio], routes: [studio.id: .network])
    #expect(shown.macs[1].line == "Sharing · this network")
    #expect(shown.macs[1].dot == .live)
    #expect(shown.macs[1].action == .open("Open"))
  }

  @Test("with no Mac open the home has no heading at all")
  func noHeadings() {
    let shown = home([work, studio])
    #expect(shown.openNow == nil)
    #expect(shown.heading == nil)
  }

  @Test("All has its heading only under Open now")
  func allUnderOpenNow() {
    #expect(home([work, studio], visit: visit(.connected(.studio))).heading == "All")
    #expect(home([work, studio], visit: visit(.connecting)).heading == nil)
  }

  @Test("the only Mac, open, leaves the list empty with no heading")
  func onlyMacOpen() {
    let shown = home([studio], visit: visit(.connected(.studio)))
    #expect(shown.openNow != nil)
    #expect(shown.macs.isEmpty)
    #expect(shown.heading == nil)
    #expect(shown.empty == nil)
  }

  @Test("with no Macs and the list read, the home says what to do on the Mac, then Scan Code with Add a Mac under it")
  func noMacs() throws {
    let shown = home([], hasPaired: false)
    let empty = try #require(shown.empty)
    #expect(empty.title == "Add your first Mac")
    #expect(empty.detail == "Pair once, then see and use it from this iPhone.")
    #expect(
      empty.steps.map { String($0.characters) } == [
        "On your Mac, open Echo's menu in the menu bar and turn on Share this Mac.",
        "Choose Pair iPhone or iPad, then scan the code it shows.",
      ]
    )
    #expect(shown.add == HomeAction(title: "Scan Code", symbol: "qrcode.viewfinder", event: .scan(.open)))
    #expect(shown.addLabelled)
    #expect(empty.other?.title == "Other ways to add a Mac")
    #expect(empty.other?.event == .main(.select(.add)))
    #expect(shown.looking == nil)
    #expect(shown.hint == nil)
  }

  @Test("with no Macs, step 2, the floating button's words and the other ways follow whether the camera can scan")
  func noMacsByCamera() throws {
    let scan = "Choose Pair iPhone or iPad, then scan the code it shows."
    let here = "Back here, pair it from the Macs Echo finds, or type its Tailscale name."
    let cameras: [(CameraAccess?, String, String, String?)] = [
      (.notAsked, scan, "Scan Code", "Other ways to add a Mac"),
      (.allowed, scan, "Scan Code", "Other ways to add a Mac"),
      (.denied, here, "Add a Mac", nil),
      (.restricted, here, "Add a Mac", nil),
      (.unavailable, here, "Add a Mac", nil),
      (nil, here, "Add a Mac", nil),
    ]
    for (camera, step, title, other) in cameras {
      let shown = home([], hasPaired: false, camera: camera)
      let empty = try #require(shown.empty)
      #expect(String(empty.steps[1].characters) == step)
      #expect(shown.add?.title == title)
      #expect(shown.addLabelled)
      #expect(empty.other?.title == other)
    }
    #expect(home([], hasPaired: false, camera: nil).empty?.note == nil)
  }

  @Test("add a Mac floats at the list's foot with the scan symbol and scans where the device can, else opens its page")
  func addFloats() throws {
    let cameras: [(CameraAccess?, MobileEvent)] = [
      (.notAsked, .scan(.open)),
      (.allowed, .scan(.open)),
      (.denied, .main(.select(.add))),
      (.restricted, .main(.select(.add))),
      (.unavailable, .main(.select(.add))),
      (nil, .main(.select(.add))),
    ]
    for (camera, event) in cameras {
      let shown = home([studio], camera: camera)
      let add = try #require(shown.add)
      #expect(add == HomeAction(title: "Add a Mac", symbol: "qrcode.viewfinder", event: event))
      #expect(!shown.addLabelled)
    }
    #expect(home([], looking: true).add != nil)
    #expect(home([], looking: true).addLabelled == false)
    #expect(home([], read: false).add == nil)
  }

  @Test("the button floats one column wide, and beside the page unless the home has no Mac, whose page is beside it")
  func floatsAdd() {
    let some = home([studio])
    #expect(some.floatsAdd(oneColumn: true))
    #expect(some.floatsAdd(oneColumn: false))
    let none = home([], hasPaired: false)
    #expect(none.floatsAdd(oneColumn: true))
    #expect(!none.floatsAdd(oneColumn: false))
    let unread = home([], read: false)
    #expect(!unread.floatsAdd(oneColumn: true))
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
      (.denied, "Echo can't use the camera. Turn on Camera for Echo in Settings.", "Open Settings"),
      (.restricted, "The camera is off on this iPhone.", nil),
      (.unavailable, "The camera can't scan right now.", nil),
    ]
    for (camera, note, openSettings) in cameras {
      let empty = try #require(home([], hasPaired: false, camera: camera).empty)
      #expect(empty.note == note)
      #expect(empty.openSettings == openSettings)
      #expect(home([], hasPaired: false, camera: camera).add?.event == .main(.select(.add)))
    }
    #expect(home([], hasPaired: false, camera: .allowed).empty?.note == nil)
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

  @Test("a look under way with no Mac listed says it is looking")
  func looking() {
    let shown = home([], hasPaired: false, looking: true)
    #expect(shown.looking == "Looking for your Macs…")
    #expect(shown.empty == nil)
    #expect(home([studio], looking: true).looking == nil)
  }

  @Test("a Mac found later joins after the others and moves none")
  func foundJoinsLast() {
    var found = mac("Garage")
    found.pairedKey = nil
    let before = home([work, studio])
    let after = home([work, studio, found])
    #expect(after.macs.map(\.id) == before.macs.map(\.id) + [found.id])
  }

  @Test("the hint shows once a Mac is paired")
  func hint() {
    var found = studio
    found.pairedKey = nil
    #expect(home([found], hasPaired: false).hint == nil)
    #expect(home([studio]).hint == "Hold a Mac to rename it, see its details or forget it.")
  }

  @Test("a visit no look lists still has its card")
  func unlistedHasCard() throws {
    let shown = home([work], visit: visit(.connected(.studio)))
    let card = try #require(shown.openNow)
    #expect(card.id == "Studio.local")
    #expect(card.name == "Studio")
    #expect(shown.macs.map(\.id) == [work.id])
    #expect(shown.heading == "All")
  }

  @Test("a sharing Mac says how it is reached")
  func sharingSaysRoute() {
    let shown = home([work, studio], routes: [work.id: .tailnet, studio.id: .network])
    #expect(shown.macs.map(\.line) == ["Sharing · Tailscale", "Sharing · this network"])
    #expect(shown.macs.map(\.spoken) == ["Work. Sharing, over Tailscale.", "Studio. Sharing, on this network."])
    #expect(shown.macs.map(\.dot) == [.live, .live])
  }

  @Test("a sharing Mac no look found a route for says Sharing alone")
  func sharingAlone() {
    let shown = home([studio])
    #expect(shown.macs.map(\.line) == ["Sharing"])
  }

  @Test("a Mac that didn't answer says when it was last opened here, and is dimmed")
  func cantReachSaysOpened() {
    var away = studio
    away.sharing = false
    let opened = [away.choiceID: now.addingTimeInterval(-72 * 3600)]
    let shown = home([away], routes: [away.id: .network], lastOpened: opened)
    #expect(shown.macs.map(\.line) == ["Can't reach · opened Tuesday"])
    #expect(shown.macs.map(\.status) == ["Can't reach"])
    #expect(shown.macs.map(\.spoken) == ["Studio. Can't reach, opened Tuesday."])
    #expect(shown.macs.map(\.isDimmed) == [true])
    #expect(shown.macs.map(\.action) == [.page])
    var offline = studio
    (offline.online, offline.sharing) = (false, nil)
    let off = home([offline], lastOpened: opened)
    #expect(off.macs.map(\.line) == ["Offline · opened Tuesday"])
  }

  @Test("a Mac never opened says only that it can't be reached")
  func cantReachAlone() {
    var away = studio
    away.sharing = false
    let shown = home([away])
    #expect(shown.macs.map(\.line) == ["Can't reach"])
  }

  @Test("a Mac not sharing says so with no dot, and is not dimmed")
  func notSharing() {
    var closed = studio
    (closed.online, closed.sharing) = (true, false)
    let shown = home([closed], lastOpened: [closed.choiceID: now])
    #expect(shown.macs.map(\.line) == ["Not sharing"])
    #expect(shown.macs.map(\.isDimmed) == [false])
    #expect(shown.macs.map(\.dot) == [nil])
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
    #expect(card.line == "Reconnecting")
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
