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
struct MobilePresenterTests {
  let studio = ListedMac(
    id: "Studio.local",
    name: "Studio",
    address: "Studio.local",
    online: true,
    sharing: true,
    otherKey: false
  )

  private let studioKey = KeyHash(bytes: Data("Studio".utf8))
  // Studio's row, chosen.
  var chosen: Chosen {
    .mac(choiceID: studio.choiceID)
  }

  let display = DisplayInfo.retina16

  private func state(
    _ macs: [ListedMac],
    paired: [PairedMac] = [],
    chosen: Chosen? = nil,
    looking: Bool = false,
    localNetworkOff: Bool = false,
    hasTunnel: Bool = true,
    name: String? = nil,
    pairedRead: Bool = true,
    visit: VisitShown? = nil,
    aside: Int? = nil,
    shape: CGSize? = nil,
    looks: MacLooks = MacLooks(),
    editing: MacEdit? = nil,
    columns: MobileColumnsChoice = MobileColumnsChoice(),
    lines: StageLines = StageLines(),
    keys: KeyRowState? = nil,
    windowItems: WindowItemsState = WindowItemsState(keysMenu: "Keys", keys: "Show Keys", customize: "Customize Keys…"),
    lift: CGFloat = 0,
    last: LastInput? = nil,
    savingOpen: Bool = false,
    typed: String = "",
    scan: ScanFacts = ScanFacts(),
    here: Here = .iPad,
    facts: PageFacts? = nil,
    trackpadRoom: Bool = false,
    lesson: PadGesture? = nil,
    padLocked: Bool = false,
    shownHeight: CGFloat? = nil,
    zoomedPad: ZoomedPad? = nil,
    zoomMoves: Bool = false,
    rowCards: KeyRowCards = KeyRowCapPresenter.cards(KeyRowChoice(), hardwareKeyboard: false),
    picks: [String: TouchMode] = [:],
    startsInControl: Bool = false,
    forgetFailed: (id: String, why: String)? = nil,
    introduction: MobileIntroductionFacts? = nil
  ) -> MobileMainState {
    MobilePresenter.state(
      directory: DirectoryFacts(
        macs: macs,
        paired: paired,
        pages: facts ?? pageFacts(macs, paired: paired, here: here),
        looks: looks,
        looking: looking,
        localNetworkOff: localNetworkOff,
        hasTunnel: hasTunnel,
        pairedRead: pairedRead
      ),
      selection: SelectionFacts(
        chosen: chosen,
        aside: aside,
        editing: editing,
        forgetFailed: forgetFailed,
        typed: typed,
        scan: scan,
        columns: columns
      ),
      visit: visit,
      picture: PictureFacts(
        shape: shape,
        lines: lines,
        lift: lift,
        last: last,
        trackpadRoom: trackpadRoom,
        lesson: lesson,
        padLocked: padLocked,
        shownHeight: shownHeight,
        zoomedPad: zoomedPad,
        zoomMoves: zoomMoves
      ),
      overlays: OverlayFacts(savingOpen: savingOpen, keys: keys, windowItems: windowItems),
      preferences: PreferenceFacts(
        name: name,
        ownName: DeviceKind.iPad.defaultName,
        rowCards: rowCards,
        picks: picks,
        startsInControl: startsInControl
      ),
      introduction: introduction
    )
  }

  // The Mac's page `state` shows, if it shows one.
  private func page(_ state: MobileMainState) -> MobileMacPageState? {
    guard case .mac(let shown) = state.stage else {
      return nil
    }
    return shown
  }

  let addPage = { (stage: MobileStageState) in
    if case .add(let page) = stage {
      return Optional(page)
    }
    return nil
  }

  // Studio, paired.
  private var pairedStudio: (mac: ListedMac, known: PairedMac) {
    var mac = studio
    mac.pairedKey = studioKey
    return (mac, PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false))
  }

  // What the pages say beyond their rows: which Macs this device opens, as the directory reads them, and nothing more.
  private func pageFacts(_ macs: [ListedMac], paired: [PairedMac], here: Here) -> PageFacts {
    var facts = PageFacts(here: here, directory: MacDirectory(paired: paired), listed: macs, lastOpened: [:])
    (facts.unpaired, facts.routes) = ([], [:])
    return facts
  }

  // A visit to Studio in `phase`, as the window shows it once connecting has shown. Its picture has the stage once it
  // shows, as a visit has it, or as `onStage` says, as for a message in its place after the first picture.
  func visit(
    _ phase: VisitPhase,
    serial: Int = 1,
    onStage: Bool? = nil,
    typed: Bool = false,
    scanned: Bool = false,
    reconnectingShown: Bool = false,
    scale: ViewerScale = .fit,
    keys: String = "",
    saving: SavingShown? = nil,
    mode: ViewerMode = .watching,
    startedControlled: Bool = false,
    pulse: Int = 0
  ) -> VisitShown {
    let (letIn, ended) =
      switch phase {
      case .connecting, .waiting: (false, false)
      case .connected, .reconnecting: (true, false)
      case .ended: (false, true)
      }
    let chrome = ViewerChromeState.studioChrome(
      phase,
      id: studio.choiceID,
      device: MobileWords.iPad,
      mode: mode,
      scale: scale,
      reconnecting: reconnectingShown,
      keys: keys,
      capped: keys,
      saving: saving
    )
    return VisitShown(
      address: "studio",
      choiceID: studio.choiceID,
      serial: serial,
      chrome: chrome,
      letIn: letIn,
      ended: ended,
      onStage: onStage ?? chrome.hasPicture,
      pulse: pulse,
      startedControlled: startedControlled,
      typed: typed,
      scanned: scanned
    )
  }

  // What Studio shows once it let the visit in and its picture has drawn.
  var watching: Watching {
    var watching = Watching(name: "Studio")
    watching.display = display
    watching.pictureShown = true
    return watching
  }

  // Studio's visit in `phase` with Studio chosen: its bar, and its page.
  private func visiting(_ phase: VisitPhase) -> (bar: HeaderState?, stage: MobileStageState) {
    let shown = state([studio], chosen: chosen, visit: visit(phase))
    return (shown.bar, shown.stage)
  }

  @Test(
    "a paired Mac's row has a menu with Rename…, Details and Forget, which asks as Settings does; a found Mac's has none"
  )
  func rowMenu() throws {
    var paired = studio
    paired.pairedKey = studioKey
    var found = studio
    (found.id, found.name, found.address) = ("Desk.local", "Desk", "Desk.local")
    let known = pairedStudio.known
    let menu = state([paired, found], paired: [known]).home.menu
    #expect(menu.rename == "Rename…")
    #expect(menu.details == "Details")
    #expect(Array(menu.forgets.keys) == ["Studio.local"])
    let forget = try #require(menu.forgets["Studio.local"])
    #expect(forget == MobilePresenter.forget(known, looks: MacLooks(), here: .iPad))
    #expect(forget.title == "Forget")
    #expect(forget.question == "Forget Studio?")
    #expect(forget.event == .forgetOpened(ListedMac.choiceID(key: studioKey)))
  }

  @Test("control on opening is offered, in a row's menu and on the card, only for a paired Mac a tap would open")
  func menuOffersControl() {
    var there = studio
    there.pairedKey = studioKey
    var notSharing = there
    (notSharing.id, notSharing.online, notSharing.sharing) = ("Off.local", true, false)
    var otherKey = there
    (otherKey.id, otherKey.otherKey) = ("Other.local", true)
    var away = there
    (away.id, away.online, away.sharing) = ("Away.local", false, nil)
    var nowhere = away
    (nowhere.id, nowhere.address) = ("Nowhere.local", nil)
    var found = studio
    found.id = "Desk.local"
    let menu = state([there, notSharing, otherKey, away, nowhere, found], paired: [pairedStudio.known]).home.menu
    #expect(menu.controllable == ["Studio.local", "Away.local"])
    let cards = [there, notSharing, away].map { state([$0], paired: [pairedStudio.known]).home.last?.control }
    #expect(cards == ["Take Control", nil, "Take Control"])
    let connecting = state([there], paired: [pairedStudio.known], visit: visit(.connecting)).home
    #expect(connecting.menu.controllable == ["Studio.local"])
  }

  @Test("with Start in Control on the card's button says Control, and nothing beside it offers the same")
  func cardSaysControl() {
    var there = studio
    there.pairedKey = studioKey
    var notSharing = there
    (notSharing.online, notSharing.sharing) = (true, false)
    let homes = [there, notSharing].map { state([$0], paired: [pairedStudio.known], startsInControl: true).home }
    #expect(homes.map(\.last?.button) == ["Control", "Try Again"])
    #expect(homes.map(\.last?.buttonSpoken) == ["Control Studio", "Try Again"])
    #expect(homes.map(\.last?.buttonSymbol) == ["cursorarrow", "arrow.clockwise"])
    #expect(homes.map(\.last?.control) == [nil, nil])
    #expect(homes.map(\.menu.controllable) == [[], []])
  }

  @Test("a Mac changed from its row has the editor at that row, and every place shows the draft")
  func rowEditor() throws {
    var paired = studio
    paired.pairedKey = studioKey
    var edit = MacEdit(.other(id: paired.choiceID), place: .onRow, own: "Studio", look: MacLook())
    edit.change(.name("Garage"))
    let drawn = state([paired], looks: edit.shown(over: MacLooks()), editing: edit)
    let editor = try #require(drawn.home.editor)
    #expect(editor.shows(.mac("Studio.local"), at: .onRow))
    #expect(editor.note == "Only this iPad uses this name.")
    #expect(drawn.home.last?.summary.name == "Garage")
    #expect(state([paired]).home.editor == nil)
  }

  @Test("with no key, the page that says Echo can't start is in front, as the home has nothing to list")
  func noKeyShowsWhy() {
    let shown = MobilePresenter.state(
      directory: DirectoryFacts(
        macs: [],
        paired: [],
        pages: PageFacts(here: .iPhone),
        looks: MacLooks(),
        hasKey: false,
        pairedRead: false
      ),
      selection: SelectionFacts(),
      visit: nil,
      picture: PictureFacts(),
      overlays: OverlayFacts(
        windowItems: WindowItemsState(keysMenu: "Keys", keys: "Show Keys", customize: "Customize Keys…")
      ),
      preferences: PreferenceFacts(ownName: DeviceKind.iPhone.defaultName)
    )
    #expect(shown.front == .page)
    #expect(shown.stage == .message(ViewerMessage(title: "Echo can’t start", body: MobileWords.keyUnreadable(.iPhone))))
    #expect(shown.home.empty == nil)
    #expect(shown.home.macs.isEmpty)
  }

  @Test("the home with no Mac says Scan Code while the camera can scan, and Add a Device once it can't, both the sheet")
  func emptyHomeScans() {
    let cameras: [(CameraAccess?, String)] = [
      (.notAsked, "Scan Code"), (.allowed, "Scan Code"), (.denied, "Add a Device"), (.restricted, "Add a Device"),
      (.unavailable, "Add a Device"), (nil, "Add a Device"),
    ]
    for (camera, title) in cameras {
      let add = state([], scan: ScanFacts(camera: camera)).home.add
      #expect(add?.title == title)
      #expect(add?.event == .scan(.open))
    }
  }

  @Test("the home's title is Echo")
  func homeTitle() {
    #expect(state([studio]).home.title == "Echo")
  }

  @Test("a Mac's page says why its Forget failed under Forget This Device, and says nothing of another Mac's")
  func forgetFailed() throws {
    let (paired, known) = pairedStudio
    let chosen = Chosen.mac(choiceID: paired.choiceID)
    let failed = state([paired], paired: [known], chosen: chosen, forgetFailed: (paired.choiceID, "No room."))
    #expect(try #require(page(failed)).links?.failure == "No room.")
    let other = state([paired], paired: [known], chosen: chosen, forgetFailed: ("key other", "No room."))
    #expect(try #require(page(other)).links?.failure == nil)
    #expect(try #require(page(state([paired], paired: [known], chosen: chosen))).links?.failure == nil)
  }

  @Test("Forget asks about a paired Mac by the name chosen for it, and sends its key")
  func forgetIdentity() {
    let key = KeyHash(bytes: Data(repeating: 3, count: 32))
    let id = "key " + key.bytes.base64EncodedString()
    var looks = MacLooks()
    looks.keep(MacLook(name: "Desk Mac", icon: .iMac), for: id)
    let mac = PairedMac(name: "Studio", address: nil, key: key, mayConnectHere: true)
    let forget = MobilePresenter.forget(mac, looks: looks, here: .iPhone)
    #expect(forget.question == MacWords.forgetQuestion("Desk Mac".inSentence))
    #expect(forget.detail == MobileWords.forgetDetail("Desk Mac".inSentence, here: .iPhone))
    #expect(forget.detail.hasSuffix("remove this iPhone too."))
    #expect(forget.event == .forgetOpened(id))
  }

  @Test("a Mac's page on iOS has no pencil, and Rename at its foot, which opens the editor on the page")
  func pageEditor() throws {
    let (paired, known) = pairedStudio
    var edit = MacEdit(.other(id: paired.choiceID), place: .onPage, own: "Studio", look: MacLook())
    edit.change(.name("Garage"))
    let chosen = Chosen.mac(choiceID: paired.choiceID)
    let looks = edit.shown(over: MacLooks())
    let shown = try #require(page(state([paired], paired: [known], chosen: chosen, looks: looks, editing: edit)))
    #expect(shown.page.edit == nil)
    #expect(shown.links?.rename == "Rename")
    #expect(shown.links?.forget.title == "Forget This Device")
    #expect(shown.links?.forget.confirm == "Forget")
    #expect(shown.links?.forget.event == .forgetOpened(paired.choiceID))
    #expect(shown.page.editor?.shows(.mac("Studio.local"), at: .onPage) == true)
    #expect(shown.page.name == "Garage")
  }

  @Test("the page says its state with the row's dot and no badge, and warns where the Mac may not be the one paired")
  func pageLine() throws {
    let (paired, known) = pairedStudio
    let chosen = Chosen.mac(choiceID: paired.choiceID)
    let reached = PageFacts(here: .iPad, routes: [paired.id: .tailnet])
    let sharing = try #require(page(state([paired], paired: [known], chosen: chosen, facts: reached)))
    #expect(sharing.page.line == "Ready · over Tailscale")
    #expect(sharing.page.dot == .live)
    #expect(sharing.page.badge == nil)
    var other = paired
    other.otherKey = true
    let caution = try #require(page(state([other], paired: [known], chosen: chosen)))
    #expect(caution.page.line == "May not be the device you paired")
    #expect(caution.page.dot == .caution)
    #expect(caution.otherKey?.pairAgain == "Pair Again…")
    #expect(sharing.otherKey == nil)
    #expect(caution.page.badge == nil)
  }

  @Test("where facts conflict, the page's line takes its row's state and dot, how it is reached only while sharing")
  func pageConflicts() throws {
    let (paired, known) = pairedStudio
    let chosen = Chosen.mac(choiceID: paired.choiceID)
    let reached = PageFacts(here: .iPad, routes: [paired.id: .tailnet])
    var otherKeyOffline = paired
    (otherKeyOffline.otherKey, otherKeyOffline.online, otherKeyOffline.sharing) = (true, false, nil)
    var offlineNotSharing = paired
    (offlineNotSharing.online, offlineNotSharing.sharing) = (false, false)
    var notSharing = paired
    notSharing.sharing = false
    var unknown = paired
    unknown.sharing = nil
    let pages = try [paired, otherKeyOffline, offlineNotSharing, notSharing, unknown].map { mac in
      try #require(page(state([mac], paired: [known], chosen: chosen, facts: reached))).page
    }
    #expect(
      pages.map(\.line) == [
        "Ready · over Tailscale", "May not be the device you paired", "Offline. Wake it, or check Tailscale.",
        "Sharing is off",
        MacWords.looking,
      ]
    )
    #expect(pages.map(\.dot) == [.live, .caution, nil, nil, nil])
    #expect(pages.map(\.badge) == [nil, nil, nil, nil, nil])
    #expect(
      pages.map(\.open) == [
        "Watch", MacWords.check, "Try Again", "Try Again", "Watch",
      ]
    )
    #expect(pages.map(\.canOpen) == [true, true, true, true, true])
    #expect(pages.map(\.note) == [nil, nil, nil, nil, nil])
  }

  @Test("the warning that a Mac may not be the one paired stays on its page for the moment before connecting shows")
  func warningStaysWhileOpening() throws {
    var mac = studio
    mac.otherKey = true
    var opening = visit(.connecting)
    opening.chrome.message = nil
    let shown = try #require(page(state([mac], chosen: chosen, visit: opening)))
    #expect(shown.page.line == MacWords.connecting)
    #expect(shown.otherKey != nil)
  }

  @Test("a quick connect keeps the Mac's page as it was pressed until the visit shows, also once the Mac let it in")
  func quickConnect() throws {
    var letIn = watching
    letIn.pictureShown = false
    for phase in [VisitPhase.connecting, .connected(letIn)] {
      var opening = visit(phase)
      opening.chrome.message = nil
      let shown = try #require(page(state([studio], chosen: chosen, visit: opening)))
      #expect(shown.page.open == "Pair")
      #expect(!shown.page.canOpen)
      #expect(shown.page.line == MacWords.connecting)
    }
  }

  @Test("the page of a Mac there but not sharing says how to turn sharing on, and no other page does")
  func pageSteps() throws {
    let (paired, known) = pairedStudio
    let chosen = Chosen.mac(choiceID: paired.choiceID)
    var off = paired
    off.sharing = false
    let shown = try #require(page(state([off], paired: [known], chosen: chosen)))
    #expect(
      shown.steps.map { String($0.characters) } == [
        "On Studio, open Echo’s menu in the menu bar.", "Turn on sharing.",
      ]
    )
    var offline = off
    offline.online = false
    var outOfReach = off
    outOfReach.online = nil
    for mac in [paired, offline, outOfReach] {
      #expect(try #require(page(state([mac], paired: [known], chosen: chosen))).steps.isEmpty)
    }
  }

  @Test(
    "the page of a Mac that is away or not sharing says Switch while another Mac is open, as opening it leaves that one"
  )
  func awaySwitches() throws {
    var offline = studio
    (offline.id, offline.address) = ("Work.local", "Work.local")
    offline.pairedKey = KeyHash(bytes: Data("Work".utf8))
    (offline.online, offline.sharing) = (false, nil)
    var outOfReach = offline
    outOfReach.online = nil
    outOfReach.sharing = false
    var notSharing = offline
    (notSharing.online, notSharing.sharing) = (true, false)
    for mac in [offline, outOfReach, notSharing] {
      let chosen = Chosen.mac(choiceID: mac.choiceID)
      let open = visit(.connected(watching))
      let shown = try #require(page(state([studio, mac], chosen: chosen, visit: open, aside: open.serial)))
      #expect(shown.page.open == "Switch")
      #expect(shown.page.canOpen)
    }
  }

  @Test("a Mac's page opens it by the words and the symbol the home's card has, also with Start in Control on")
  func opensAsTheCard() throws {
    let (paired, known) = pairedStudio
    for controls in [false, true] {
      let main = state([paired], paired: [known], chosen: .mac(choiceID: paired.choiceID), startsInControl: controls)
      let (shown, card) = (try #require(page(main)), try #require(main.home.last))
      #expect(shown.page.open == card.button)
      #expect(shown.openSymbol == card.buttonSymbol)
      #expect(shown.openSpoken == card.buttonSpoken)
    }
  }

  @Test("the page of an offline Mac with no address to try leaves its button off")
  func offlineNowhere() throws {
    var (mac, known) = pairedStudio
    (mac.online, mac.address) = (false, nil)
    let shown = try #require(page(state([mac], paired: [known], chosen: .mac(choiceID: mac.choiceID))))
    #expect(!shown.page.canOpen)
    #expect(shown.page.open == MobileWords.offlineButton)
  }

  @Test("the page's facts say when it was last opened, its address and how fingers point")
  func pageFacts() throws {
    let (paired, known) = pairedStudio
    let chosen = Chosen.mac(choiceID: paired.choiceID)
    let picks = [paired.choiceID: TouchMode.trackpad]
    let shown = try #require(page(state([paired], paired: [known], chosen: chosen, picks: picks)))
    let facts = try #require(shown.facts)
    #expect(facts.id == paired.choiceID)
    #expect(facts.lastOpened == "Last opened")
    #expect(facts.opened == "Not yet")
    #expect(facts.address == "Address")
    #expect(facts.reachedAt == "Studio.local")
    #expect(facts.pointing == MobileSettingsPresenter.pointingMenu(picked: .trackpad))
    #expect(shown.page.note == nil)
  }

  @Test("a Mac not paired has no facts, and its button and note say what pairing asks")
  func unpairedPage() throws {
    let found = PageFacts(here: .iPad, unpaired: [studio.id])
    let shown = try #require(page(state([studio], chosen: chosen, facts: found)))
    #expect(shown.facts == nil)
    #expect(shown.links == nil)
    #expect(shown.page.open == "Pair")
    #expect(shown.openSpoken == "Pair with Studio")
    #expect(shown.page.note == MacWords.asksToAllow(here: .iPad))
  }

  @Test("the page of a Mac that can't be reached tries it again")
  func cantReachTriesAgain() throws {
    var (away, known) = pairedStudio
    (away.online, away.sharing) = (nil, false)
    known.routes = [try #require(TailnetRoute(.ipv4, bytes: [100, 101, 102, 103]))]
    let shown = try #require(page(state([away], paired: [known], chosen: .mac(choiceID: away.choiceID))))
    #expect(shown.page.line == "Can’t reach it from here")
    #expect(shown.page.dot == nil)
    #expect(shown.page.canOpen)
    #expect(shown.page.open == "Try Again")
  }

  @Test("the saving mark stands in the bar while the iPad saves, and its card shows only once the person opened it")
  func savingCard() {
    let lowPower = SavingShown(reason: .lowPowerMode, cap: .thirty, sleepsSooner: false, saveEnergy: true)
    let saves = visit(.connected(watching), saving: lowPower)
    let shut = state([studio], chosen: chosen, visit: saves)
    #expect(shut.bar?.saving?.symbol == "leaf.fill")
    #expect(shut.savingCard == nil)
    let open = state([studio], chosen: chosen, visit: saves, savingOpen: true)
    #expect(open.savingCard?.title == "Low Power Mode is on")
    #expect(open.savingCard == saves.chrome.savingCard)
    // Once nothing is saved the mark goes, and its card with it.
    let nothing = SavingShown(reason: nil, cap: .sixty, sleepsSooner: false, saveEnergy: false)
    let lifted = state([studio], chosen: chosen, visit: visit(.connected(watching), saving: nothing), savingOpen: true)
    #expect(lifted.bar?.saving == nil)
    #expect(lifted.savingCard == nil)
  }

  @Test("while the card says the iPad is hot, the picture's note doesn't say it too")
  func hotSaidOnce() {
    let hot = SavingShown(reason: .hot, cap: .fifteen, sleepsSooner: false, saveEnergy: true, note: .hot)
    let saves = visit(.connected(watching), saving: hot)
    let shut = state([studio], chosen: chosen, visit: saves)
    #expect(shut.picture?.chrome.note == "This iPad is hot. Studio’s picture is slower until it cools.")
    let open = state([studio], chosen: chosen, visit: saves, savingOpen: true)
    #expect(open.savingCard?.title == "This iPad is hot")
    #expect(open.picture?.chrome.note == nil)
    // A note about anything else stays.
    var watched = watching
    watched.control = .watchOnly
    let only = visit(.connected(watched), saving: hot)
    let kept = state([studio], chosen: chosen, visit: only, savingOpen: true)
    #expect(kept.savingCard?.title == "This iPad is hot")
    #expect(kept.picture?.chrome.note == ViewerWords.watchOnly("Studio"))
  }

  @Test("with no Mac known nothing is chosen and the page says how to add the first, with words for the list beside it")
  func welcomeWithNoMac() throws {
    let shown = state([], looking: true)
    #expect(shown.selected == nil)
    #expect(shown.stage == .welcome)
    #expect(shown.home.empty?.waits == "Your devices show here once you pair one.")
  }

  @Test("before the first pairing a Mac found nearby is in the welcome, and shows its page once the person chose it")
  func foundFirst() throws {
    let found = state([studio])
    #expect(found.selected == nil)
    #expect(found.stage == .welcome)
    let chosen = state([studio], chosen: .mac(choiceID: "Studio.local"))
    #expect(chosen.selected == .mac("Studio.local"))
    #expect(page(chosen)?.page.name == "Studio")
    #expect(state([studio], chosen: .mac(choiceID: "gone")).stage == .welcome)
  }

  @Test("a first pairing by a name typed leaves the welcome up until it has something to say")
  func firstBegins() {
    var begins = visit(.connecting, typed: true)
    begins.chrome.message = nil
    #expect(state([], chosen: .add, visit: begins).stage == .welcome)
    let connecting = visit(.connecting, typed: true)
    #expect(state([], chosen: .add, visit: connecting).stage.note != nil)
  }

  @Test("before the first pairing, a chosen Mac that is gone gives way to the Mac being paired, not to the welcome")
  func livePairingComesBack() {
    let gone = Chosen.mac(choiceID: "gone")
    let pairing = visit(.waiting(SampleCode.code, matched: false))
    let shown = state([studio], chosen: gone, visit: pairing, aside: pairing.opening)
    #expect(shown.selected == .mac("Studio.local"))
    #expect(shown.stage.note?.code != nil)
  }

  @Test("the sheet for adding a Mac holds the page for adding one, whatever is chosen")
  func sheetHoldsAddPage() throws {
    let up = ScanFacts(camera: .allowed, isUp: true, showsCamera: true)
    let chosen = Chosen.mac(choiceID: "Studio.local")
    let sheet = try #require(state([studio], chosen: chosen, scan: up).scan)
    let page = try #require(addPage(state([studio], chosen: .add, scan: up).stage))
    #expect(sheet.page == page)
    #expect(sheet.camera)
    #expect(state([studio], scan: ScanFacts(camera: .denied, isUp: true)).scan?.camera == false)
  }

  @Test("until the paired Macs are read, nothing is chosen and the page is bare")
  func nothingUntilPairedRead() {
    let shown = state([], chosen: .add, pairedRead: false)
    #expect(shown.selected == nil)
    #expect(shown.stage == .ground)
  }

  @Test("under the introduction the page and its bar are bare, also as a visit pairs there, until that has its picture")
  func underIntroduction() {
    let shown = { [self] (visit: VisitShown) in
      let facts = MobileIntroductionFacts(step: .find, here: .iPad, macs: [studio], visit: visit)
      return state([studio], chosen: chosen, visit: visit, introduction: facts)
    }
    let pairing = shown(visit(.waiting(SampleCode.code, matched: false)))
    #expect(pairing.introduction?.frame.step == .find)
    #expect(pairing.stage == .ground)
    #expect(pairing.bar == nil)
    let open = shown(visit(.connected(watching)))
    #expect(open.introduction == nil)
    #expect(open.stage == .picture)
    #expect(open.bar != nil)
  }

  @Test("the sheet over the introduction's page leaves out a Mac a visit found nobody at, as that page does")
  func sheetUnderIntroduction() throws {
    var gone = studio
    gone.id = "Den.local"
    gone.sharing = false
    let facts = MobileIntroductionFacts(step: .find, here: .iPad, macs: [studio, gone])
    let sheet = try #require(state([studio, gone], scan: ScanFacts(isUp: true), introduction: facts).scan)
    let listed = sheet.page.groups.flatMap(\.macs)
    #expect(listed.map(\.id) == ["Studio.local"])
  }

  @Test("a Mac found on this network is listed with Pair")
  func foundMacPairs() throws {
    var shown = state([studio])
    #expect(shown.home.nearby.map(\.id) == ["Studio.local"])
    shown = state([studio], chosen: .add)
    let page = try #require(addPage(shown.stage))
    let found = page.groups.flatMap(\.macs)
    #expect(found.map(\.id) == ["Studio.local"])
    #expect(page.groups.first?.macs.first?.canOpen == true)
    #expect(page.pair == MobileWords.pair)
  }

  @Test("the page for adding a Mac says what to type only once what is typed can't be a name or an address")
  func typeHelp() throws {
    let needs = try ["", "studio-", "studio_1"].map { typed in
      try #require(addPage(state([], chosen: .add, typed: typed).stage)).needsTypeHelp
    }
    #expect(needs == [false, false, true])
  }

  @Test("a refused Local Network says so with Open Settings")
  func localNetworkRefused() throws {
    let refused = try #require(addPage(state([], chosen: .add, localNetworkOff: true).stage))
    let open = try #require(addPage(state([], chosen: .add).stage))
    #expect(refused.localNetwork?.text == MobileWords.localNetworkOff)
    #expect(refused.localNetwork?.openSettings == MobileWords.openSettings)
    #expect(open.localNetwork == nil)
  }

  @Test("the page of a Mac only this network reaches says Local Network is off for Echo, with the page's blue button")
  func localNetworkOffOnPage() throws {
    let (near, known) = pairedStudio
    var away = near
    (away.online, away.sharing) = (nil, false)
    let chosen = Chosen.mac(choiceID: near.choiceID)
    let hidden = try #require(page(state([away], paired: [known], chosen: chosen, localNetworkOff: true)))
    #expect(hidden.localNetwork?.text == MobileWords.localNetworkOff)
    #expect(hidden.page.note == nil)
    #expect(hidden.away?.addByName == "Add by Name")
    #expect(hidden.localNetwork?.isPrimary == true && !hidden.isPrimary)
    let reached = try #require(page(state([near], paired: [known], chosen: chosen, localNetworkOff: true)))
    #expect(reached.localNetwork == nil)
    var routed = known
    routed.routes = [try #require(TailnetRoute(.ipv4, bytes: [100, 101, 102, 103]))]
    let offline = try #require(page(state([away], paired: [routed], chosen: chosen, localNetworkOff: true)))
    #expect(offline.localNetwork == nil)
    #expect(offline.away == nil)
    let noTunnel = state([away], paired: [routed], chosen: chosen, localNetworkOff: true, hasTunnel: false)
    #expect(page(noTunnel)?.localNetwork?.text == MobileWords.localNetworkOff)
    #expect(page(noTunnel)?.away == nil)
  }

  @Test("a visit nothing answered blames Local Network while it is off, over Open Settings, but not at a tailnet name")
  func localNetworkOffEndsVisit() throws {
    let (mac, known) = pairedStudio
    let unanswered = VisitPhase.ended(.cantReach(afterDrop: false))
    let ending = { (address: String, off: Bool) in
      let visit = VisitShown.studio(unanswered, choiceID: mac.choiceID, address: address)
      let chosen = Chosen.mac(choiceID: mac.choiceID)
      return state([mac], paired: [known], chosen: chosen, localNetworkOff: off, visit: visit).stage.note
    }
    let hidden = try #require(ending("studio.local", true))
    #expect(hidden.title == "Can’t reach Studio")
    #expect(hidden.body == MobileWords.localNetworkOff)
    #expect(hidden.action == ViewerAction(title: "Open Settings", event: .openSystemSettings, isDefault: true))
    #expect(hidden.secondary == ViewerAction(title: "Try Again", event: .again))
    let unhidden = try #require(ending("studio.local", false))
    #expect(unhidden.action?.event == .again)
    #expect(ending("studio.example.ts.net", true) == unhidden)
  }

  @Test("on the introduction's page that visit blames Local Network too, over Close, and Return never opens Settings")
  func localNetworkOffUnderIntroduction() throws {
    let visit = VisitShown.studio(.ended(.cantReach(afterDrop: false)), choiceID: studio.choiceID)
    let ending = { [self] (off: Bool) in
      let facts = MobileIntroductionFacts(step: .find, here: .iPhone, visit: visit)
      return state([], localNetworkOff: off, visit: visit, introduction: facts).introduction?.frame
    }
    let hidden = try #require(ending(true))
    #expect(hidden.title == "Can’t reach Studio")
    #expect(hidden.line == MobileWords.localNetworkOff)
    let openSettings = MainEvent.viewer(.openSystemSettings)
    #expect(hidden.main == IntroductionButton(title: "Open Settings", event: openSettings, isProminent: true))
    #expect(hidden.quiet == IntroductionButton(title: "Close", event: .viewer(.close)))
    #expect(ending(false)?.main?.event == .viewer(.again))
  }

  @Test("nothing found shows no section but that a look is under way or found none, and nothing while Echo can't look")
  func saysNothingFound() throws {
    var known = studio
    known.pairedKey = studioKey
    let paired = [pairedStudio.known]
    let found = try #require(addPage(state([studio], chosen: .add).stage))
    let looking = try #require(addPage(state([], chosen: .add, looking: true).stage))
    let none = try #require(addPage(state([], chosen: .add).stage))
    let refused = try #require(addPage(state([], chosen: .add, localNetworkOff: true).stage))
    let onlyPaired = try #require(addPage(state([known], paired: paired, chosen: .add).stage))
    #expect(found.groups == [AddMacGroupState(title: "On this network", macs: found.groups.first?.macs ?? [])])
    let macs = found.groups.flatMap(\.macs)
    #expect(macs.map(\.id) == ["Studio.local"])
    for page in [looking, none, refused, onlyPaired] {
      #expect(page.groups.isEmpty)
    }
    let what = "On the device you want to see, open Echo and turn on sharing."
    #expect(looking.none == AddMacNoneState(title: "Looking for your devices…", detail: what))
    #expect(none.none == AddMacNoneState(title: "No other devices found", detail: what))
    #expect(onlyPaired.none == none.none)
    #expect(found.none == nil && refused.none == nil)
  }

  @Test("the Macs found are grouped by where they were found, on this network then on Tailscale, each only with one")
  func groupedByWhere() throws {
    let office = ListedMac(
      id: "100.64.0.2",
      name: "Office",
      address: "100.64.0.2",
      online: true,
      sharing: true,
      otherKey: false
    )
    let both = PageFacts(here: .iPhone, routes: [studio.id: .network, office.id: .tailnet])
    let tailnetOnly = PageFacts(here: .iPhone, routes: [office.id: .tailnet])
    let found = try #require(addPage(state([studio, office], chosen: .add, facts: both).stage))
    let away = try #require(addPage(state([office], chosen: .add, facts: tailnetOnly).stage))
    #expect(found.groups.map(\.title) == ["On this network", "On Tailscale"])
    #expect(found.groups.map { $0.macs.map(\.id) } == [["Studio.local"], ["100.64.0.2"]])
    #expect(away.groups.map(\.title) == ["On Tailscale"])
  }

  @Test("until the first pairing a row says what Macs will see this device as")
  func seenAsUntilPaired() throws {
    let paired = pairedStudio.known
    let add = try #require(addPage(state([studio], chosen: .add).stage))
    let named = try #require(addPage(state([studio], chosen: .add, name: "Maya’s iPad").stage))
    let addPaired = try #require(addPage(state([studio], paired: [paired], chosen: .add).stage))
    #expect(add.seenAs == SeenAsState(title: "This iPad’s name", name: "iPad"))
    #expect(named.seenAs?.name == "Maya’s iPad")
    #expect(addPaired.seenAs == nil)
  }

  @Test("the name field shows on a Mac's page until the first pairing")
  func nameFieldUntilPaired() {
    let paired = pairedStudio.known
    let chosen = Chosen.mac(choiceID: "Studio.local")
    guard let naming = page(state([studio], chosen: chosen, name: "Maya’s iPad"))?.naming,
      let withPaired = page(state([studio], paired: [paired], chosen: chosen, name: "Maya’s iPad"))
    else {
      Issue.record("the pages didn't show")
      return
    }
    #expect(
      naming
        == NameFieldState(label: MobileWords.seesAs("Studio", here: .iPad), text: "Maya’s iPad", placeholder: "iPad")
    )
    #expect(withPaired.naming == nil)
  }

  @Test("on an iPhone, the row for its name and a Mac's page name this iPhone")
  func iPhoneNamesItself() {
    let chosen = Chosen.mac(choiceID: "Studio.local")
    let found = PageFacts(here: .iPhone, unpaired: [studio.id])
    guard case .add(let add) = state([studio], chosen: .add, here: .iPhone).stage,
      let shown = page(state([studio], chosen: chosen, name: "", here: .iPhone, facts: found))
    else {
      Issue.record("the pages didn't show")
      return
    }
    #expect(add.seenAs?.title == "This iPhone’s name")
    #expect(shown.naming?.label == "Studio will see this iPhone as")
    #expect(shown.page.note == "It will ask someone there to allow this iPhone.")
  }

  @Test("a visit to a name typed shows on the page for adding a Mac, also once a look lists its Mac")
  func typedVisitOnAddPage() {
    let visit = visit(.waiting(SampleCode.code, matched: false), typed: true)
    let shown = state([studio], chosen: .add, visit: visit)
    #expect(shown.selected == .add)
    #expect(shown.bar != nil)
  }

  @Test("a visit a scan began shows on the page for adding a Mac, also once a look lists its Mac")
  func scannedVisitOnAddPage() {
    let visit = visit(.waiting(nil, matched: true), scanned: true)
    let shown = state([studio], chosen: .add, visit: visit)
    #expect(shown.selected == .add)
    #expect(shown.bar != nil)
    #expect(shown.stage == visit.chrome.message.map(MobileStageState.message))
  }

  @Test("a visit to the chosen Mac that no look lists shows the code to compare, not the first Mac's page")
  func unlistedVisitShowsItsCode() {
    let work = ListedMac(
      id: "Work.local",
      name: "Work",
      address: "Work.local",
      online: true,
      sharing: true,
      otherKey: false
    )
    let pairing = visit(.waiting(SampleCode.code, matched: false))
    let shown = state([work], paired: [pairedStudio.known], chosen: chosen, visit: pairing)
    #expect(shown.selected == nil)
    #expect(shown.stage.note?.code != nil)
  }

  @Test("a visit from a row no look lists any more chooses no row, as no Mac is being added beside the list")
  func visitWithoutARow() {
    let work = ListedMac(
      id: "Work.local",
      name: "Work",
      address: "Work.local",
      online: true,
      sharing: true,
      otherKey: false
    )
    let shown = state([work], chosen: chosen, visit: visit(.ended(.cantReach(afterDrop: false))))
    #expect(shown.bar?.name == "Studio")
    #expect(shown.selected == nil)
  }

  @Test("the page offers to scan a Mac's code before the camera was asked for and once allowed")
  func scanOffered() throws {
    for camera in [CameraAccess.notAsked, .allowed] {
      let page = try #require(addPage(state([], chosen: .add, scan: ScanFacts(camera: camera)).stage))
      #expect(page.scan == AddMacScanState(scan: "Scan its code", note: nil, openSettings: nil))
    }
  }

  @Test("with no scanner the page offers no scan, and names its groups, its field and where Echo is downloaded")
  func noScan() throws {
    let page = try #require(addPage(state([studio], chosen: .add).stage))
    #expect(page.scan == nil)
    #expect(!page.groups.isEmpty)
    #expect(page.tailscale == "Its Tailscale name")
    #expect(page.tailscaleExample == "my-macbook-pro")
    #expect(page.before == "Before you pair")
    #expect(page.getEcho == "Get Echo for a device")
    #expect(page.site == "echotail.net")
    #expect(page.link?.host() == page.site)
  }

  @Test("a Mac found that can be paired with says Not paired with no dot, and one that can't keeps why")
  func foundSaysNotPaired() throws {
    let unshared = ListedMac(
      id: "Den.local",
      name: "Den",
      address: "Den.local",
      online: true,
      sharing: false,
      otherKey: false
    )
    let page = try #require(addPage(state([studio, unshared], chosen: .add).stage))
    let macs = page.groups.flatMap(\.macs)
    #expect(macs.map(\.detail) == ["Not paired", MacWords.sharingOff])
    #expect(macs.map(\.canOpen) == [true, false])
    #expect(macs.first?.dot == nil)
  }

  @Test(
    "with the camera refused the page says so in place of the row that scans, with Open Settings only where it helps"
  )
  func cameraOff() throws {
    let denied = try #require(addPage(state([], chosen: .add, scan: ScanFacts(camera: .denied)).stage))
    let restricted = try #require(
      addPage(state([], chosen: .add, scan: ScanFacts(camera: .restricted), here: .iPhone).stage)
    )
    #expect(denied.scan?.note == MobileWords.cameraDenied)
    #expect(denied.scan?.openSettings == MobileWords.openSettings)
    #expect(restricted.scan?.note == "The camera is off on this iPhone.")
    #expect(restricted.scan?.openSettings == nil)
  }

  @Test("a camera that is allowed and still can't scan says why, with no button")
  func cameraUnavailable() throws {
    let page = try #require(addPage(state([], chosen: .add, scan: ScanFacts(camera: .unavailable)).stage))
    #expect(page.scan?.note == "The camera can’t scan right now.")
    #expect(page.scan?.openSettings == nil)
  }

  @Test("after a read the sheet says the Mac was scanned and that it connects, then to click Allow there")
  func scanWait() throws {
    let waits = ScanFacts(camera: .allowed, isUp: true, waitsFor: "Studio")
    let held = try #require(state([], scan: waits, here: .iPhone).scan?.wait)
    #expect(held.scanned == "Scanned Studio")
    #expect(held.title == "Connecting to Studio…")
    #expect(held.detail == nil)
    #expect(held.waiting == "Waiting for Studio")
    #expect(held.cancel == "Cancel")
    #expect(held.device == "iphone")
    let connecting = visit(.connecting, scanned: true)
    #expect(state([], visit: connecting, scan: waits, here: .iPhone).scan?.wait == held)
    let asked = visit(.waiting(nil, matched: true), scanned: true)
    let asks = try #require(state([], visit: asked, scan: waits, here: .iPhone).scan?.wait)
    #expect(asks.title == "Click Allow on Studio")
    #expect(asks.detail == "The sheet that showed the code now asks to allow this iPhone. No numbers to compare.")
    #expect(state([], scan: ScanFacts(camera: .allowed, isUp: true)).scan?.wait == nil)
  }

  @Test("the scan sheet is up only while the rule says so, and says how to scan or what was wrong with the last read")
  func scanSheet() {
    #expect(state([], scan: ScanFacts(camera: .allowed)).scan == nil)
    let aiming = state([], scan: ScanFacts(camera: .allowed, isUp: true)).scan
    #expect(aiming?.aim == MobileWords.scanAim)
    #expect(aiming?.note == nil)
    let notEcho = state([], scan: ScanFacts(camera: .allowed, isUp: true, refused: .notEcho)).scan
    #expect(notEcho?.note == MobileWords.notEchoCode)
    let newer = state([], scan: ScanFacts(camera: .allowed, isUp: true, refused: .newer)).scan
    #expect(newer?.note == MobileWords.newerCode)
  }

  @Test(
    "the scan sheet is titled for scanning while that is all it is for, through a read, and for adding a Mac otherwise"
  )
  func scanSheetTitle() {
    let scanning = [
      ScanFacts(camera: .allowed, isUp: true, showsCamera: true),
      ScanFacts(camera: .allowed, isUp: true, waitsFor: "Studio"),
    ]
    #expect(scanning.map { state([], scan: $0).scan?.title } == scanning.map { _ in "Scan the Code" })
    let others = [
      ScanFacts(camera: .allowed, isUp: true),
      ScanFacts(camera: .allowed, isUp: true, showsCamera: true, nameAsks: 1),
    ]
    #expect(others.map { state([], scan: $0).scan?.title } == others.map { _ in "Add a Device" })
  }

  @Test("the way to type a Mac's name keeps its room through the wait a read began, and has none with no camera")
  func typeNameKeepsItsRoom() {
    let kept = [
      ScanFacts(camera: .allowed, isUp: true, showsCamera: true),
      ScanFacts(camera: .allowed, isUp: true, waitsFor: "Studio"),
    ]
    #expect(kept.map { state([], scan: $0).scan?.typeName } == kept.map { _ in MobileWords.typeName })
    #expect(state([], scan: ScanFacts(camera: .denied, isUp: true)).scan?.typeName == nil)
  }

  @Test("a paired Mac with no route says how to get one")
  func noRouteAway() throws {
    var away = studio
    (away.online, away.sharing, away.pairedKey) = (nil, false, studioKey)
    var paired = pairedStudio.known
    let chosen = Chosen.mac(choiceID: away.choiceID)
    let shown = try #require(page(state([away], paired: [paired], chosen: chosen)))
    #expect(shown.away?.title == "Away from home?")
    #expect(shown.away?.detail == "Needs Tailscale on both")
    #expect(shown.away?.addByName == "Add by Name")
    #expect(shown.page.note?.contains("Studio") == true)
    paired.routes = [try #require(TailnetRoute(.ipv4, bytes: [100, 101, 102, 103]))]
    let routed = try #require(page(state([away], paired: [paired], chosen: chosen)))
    #expect(routed.away == nil)
  }

  @Test("a Mac never paired that didn't answer says so on its page, and nothing of being away from home")
  func unpairedOutOfReach() throws {
    var silent = studio
    (silent.online, silent.sharing) = (nil, false)
    let chosen = Chosen.mac(choiceID: silent.choiceID)
    let shown = try #require(page(state([silent], paired: [pairedStudio.known], chosen: chosen)))
    #expect(shown.page.line == MobileWords.cantReachHere)
    #expect(shown.away == nil)
  }

  @Test("a Mac that can be reached has no away note")
  func reachedMacHasNoAwayNote() throws {
    var known = studio
    known.pairedKey = studioKey
    let paired = pairedStudio.known
    let chosen = Chosen.mac(choiceID: known.choiceID)
    let shown = try #require(page(state([known], paired: [paired], chosen: chosen)))
    #expect(shown.away == nil)
  }

  @Test("connecting, how it ended and connecting again are one note on the page, each saying its own")
  func connectingAndEndingAreOneNote() throws {
    let connecting = try #require(visiting(.connecting).stage.note)
    let ended = try #require(visiting(.ended(.cantReach(afterDrop: false))).stage.note)
    #expect(connecting.isBusy)
    #expect(!ended.isBusy)
    #expect(ended.action?.event == .again)
    #expect(ended.title != connecting.title)
  }

  @Test("while connecting, the bar's button is the visit's way out, before the Mac let this device in and after")
  func leavesFromTheBar() throws {
    for phase in [VisitPhase.connecting, .connected(Watching(name: "Studio"))] {
      let wayOut = try #require(visit(phase).chrome.trailing)
      #expect(visiting(phase).bar?.leave == wayOut)
    }
  }

  @Test("an ended visit's page only goes on, and its Close is the bar's, apart from leaving a visit under way")
  func endedClosesInTheBar() throws {
    let (bar, stage) = visiting(.ended(.stopped))
    guard case .message(let message) = stage else {
      Issue.record("the ending didn't show")
      return
    }
    #expect(try #require(bar).leave == nil)
    #expect(bar?.close == "Close")
    #expect(message.secondary?.event == .again)
    #expect(message.action == nil)
  }

  @Test("the picture takes the shown display's shape")
  func pictureTakesDisplayShape() {
    let shape = CGSize(width: Int(display.pixelWidth), height: Int(display.pixelHeight))
    let shown = state([studio], chosen: chosen, visit: visit(.connected(watching)), shape: shape)
    #expect(shown.stage == .picture)
    #expect(shown.picture?.shape == shape)
    let unknown = state([studio], chosen: chosen, visit: visit(.connected(Watching(name: "Studio"))))
    #expect(unknown.picture != nil)
    #expect(unknown.picture?.shape == nil)
    #expect(state([studio], chosen: chosen).picture == nil)
  }

  @Test("the keys row shows only over the picture, which rises as the stage says")
  func keysOverThePicture() {
    let row = KeyRowCapPresenter.state(KeyRowDisplay(), isEnabled: true)
    let shown = state([studio], chosen: chosen, visit: visit(.connected(watching)), keys: row, lift: 24)
    #expect(shown.keys == row)
    #expect(shown.picture?.lift == 24)
    let connecting = state([studio], chosen: chosen, visit: visit(.connecting), keys: row)
    #expect(connecting.keys == nil)
  }

  @Test("the window's items stand in the bar's View menu only while there is a visit")
  func windowItems() {
    let visiting = state([studio], chosen: chosen, visit: visit(.connected(watching)))
    #expect(visiting.windowItems?.keys == "Show Keys")
    #expect(state([studio], chosen: chosen).windowItems == nil)
  }

  @Test("Actions leaves the bar's menu while the keys row holds it")
  func actionsOnThePage() {
    var items = WindowItemsState(keysMenu: "Keys", keys: "Hide Keys", customize: "Customize Keys…")
    items.palette = "Actions"
    let row = KeyRowCapPresenter.state(KeyRowDisplay(), isEnabled: true)
    let live = visit(.connected(watching), mode: .controlling)
    #expect(state([studio], chosen: chosen, visit: live, keys: row, windowItems: items).windowItems?.menuPalette == nil)
    #expect(state([studio], chosen: chosen, visit: live, windowItems: items).windowItems?.menuPalette == "Actions")
  }

  @Test("at 100% the picture has no shape to fit its room by, and scrolls in it")
  func actualSizeHasNoShape() {
    let shape = CGSize(width: Int(display.pixelWidth), height: Int(display.pixelHeight))
    let actual = state([studio], chosen: chosen, visit: visit(.connected(watching), scale: .actual), shape: shape)
    #expect(actual.stage == .picture)
    #expect(actual.picture != nil)
    #expect(actual.picture?.shape == nil)
  }

  @Test("zoomed past Fit the card knows how tall the picture shows")
  func zoomedPictureHeight() throws {
    let zoomed = visit(.connected(watching), scale: .actual)
    #expect(try #require(state([studio], chosen: chosen, visit: zoomed, shownHeight: 300).picture).shownHeight == 300)
    let fit = visit(.connected(watching))
    #expect(try #require(state([studio], chosen: chosen, visit: fit, shownHeight: 300).picture).shownHeight == nil)
  }

  @Test("zoomed past Fit the card knows how far while the trackpad stays under the picture, and at Fit it doesn't")
  func zoomedPad() throws {
    let pad = ZoomedPad(display: CGSize(width: 1512, height: 982), zoom: 2)
    let zoomed = visit(.connected(watching), scale: .actual, mode: .controlling)
    let past = try #require(state([studio], chosen: chosen, visit: zoomed, trackpadRoom: true, zoomedPad: pad).picture)
    #expect(past.zoomedPad == pad)
    let fit = visit(.connected(watching), mode: .controlling)
    #expect(try #require(state([studio], chosen: chosen, visit: fit, zoomedPad: pad).picture).zoomedPad == nil)
  }

  @Test("while a zoom past Fit moves the picture from Fit, the card is told, and the watching bar stays as it is")
  func zoomMovingFromFit() throws {
    let shape = CGSize(width: Int(display.pixelWidth), height: Int(display.pixelHeight))
    let fit = visit(.connected(watching))
    let moving = try #require(state([studio], chosen: chosen, visit: fit, shape: shape, zoomMoves: true).picture)
    #expect(moving.zoomMoves)
    #expect(moving.shape == shape)
    let resting = try #require(state([studio], chosen: chosen, visit: fit, shape: shape).picture)
    #expect(resting.zoomMoves == false)
    #expect(moving.watching != nil)
    #expect(moving.watching == resting.watching)
  }

  @Test("a paused picture's overlay is dimmed, and says Reconnecting once the pause has lasted")
  func pausedPictureDimmed() throws {
    let paused = state([studio], chosen: chosen, visit: visit(.reconnecting(watching)))
    #expect(paused.stage == .picture)
    let overlay = try #require(paused.picture?.chrome)
    #expect(overlay.dimmed)
    #expect(overlay.reconnecting == nil)
    let lasted = visit(.reconnecting(watching), reconnectingShown: true)
    let lasting = try #require(state([studio], chosen: chosen, visit: lasted).picture?.chrome)
    #expect(lasting.dimmed)
    #expect(lasted.chrome.reconnecting != nil)
    #expect(lasting.reconnecting == lasted.chrome.reconnecting)
    let live = try #require(state([studio], chosen: chosen, visit: visit(.connected(watching))).picture?.chrome)
    #expect(!live.dimmed)
  }

  @Test("the pad says which Mac is looked for once a pause has lasted, and what to check once it goes on")
  func pausedPadSearches() throws {
    func search(_ phase: VisitPhase, shown: Bool) throws -> PadSearchState? {
      let visit = visit(phase, reconnectingShown: shown)
      return try #require(state([studio], chosen: chosen, visit: visit).picture).search
    }
    #expect(try search(.connected(watching), shown: true) == nil)
    #expect(try search(.reconnecting(watching), shown: false) == nil)
    let lasting = try #require(try search(.reconnecting(watching), shown: true))
    #expect(lasting.title == "Looking for Studio")
    #expect(!lasting.showsDetail)
    var still = visit(.reconnecting(watching), reconnectingShown: true)
    still.chrome.reconnectingDetail = "Still trying"
    let going = try #require(state([studio], chosen: chosen, visit: still).picture)
    #expect(going.search?.showsDetail == true)
    #expect(going.search?.detail == ViewerWords.keepsTrying)
  }

  @Test("back after some minutes the pad says how long, until the pause goes on; the note, why control was given back")
  func backAfterAWhile() throws {
    func picture(_ phase: VisitPhase, _ away: AwayReturn, still: Bool = false) throws -> MobilePictureState {
      var visit = visit(phase, reconnectingShown: true)
      visit.chrome.reconnectingDetail = still ? "Still trying" : nil
      var lines = StageLines()
      lines.away = away
      return try #require(state([studio], chosen: chosen, visit: visit, lines: lines).picture)
    }
    let serial = visit(.connected(watching)).serial
    var away = AwayReturn(serial: serial, away: .seconds(6 * 60 + 40), gaveBack: true)
    let search = try #require(try picture(.reconnecting(watching), away).search)
    #expect(search.title == "Reconnecting to Studio")
    #expect(search.detail == "You were away for 6 minutes. It opens to watch. Take control when you’re ready.")
    #expect(search.showsDetail)
    #expect(try picture(.reconnecting(watching), away, still: true).search?.title == "Looking for Studio")
    let watched = AwayReturn(serial: serial, away: .seconds(180), gaveBack: false)
    #expect(try picture(.reconnecting(watching), watched).search?.detail == "You were away for 3 minutes.")
    away.isBack = true
    #expect(try picture(.reconnecting(watching), away).search?.title == "Looking for Studio")
  }

  @Test("the list of Macs is away while a picture shows and beside the page while none does")
  func pictureHasTheWindow() {
    #expect(state([studio], chosen: chosen, visit: visit(.connected(watching))).columns == .page)
    #expect(state([studio], chosen: chosen, visit: visit(.reconnecting(watching))).columns == .page)
    #expect(state([studio], chosen: chosen, visit: visit(.ended(.stopped))).columns == .both)
    #expect(state([studio], chosen: chosen).columns == .both)
  }

  @Test("a message in the picture's place keeps the list away while the visit goes on")
  func messageInPicturesPlaceKeepsListAway() {
    var locked = watching
    locked.locked = true
    var stopped = watching
    stopped.pictureProblem = .pictureFailed
    for phase in [VisitPhase.connected(locked), .connected(stopped)] {
      let shown = state([studio], chosen: chosen, visit: visit(phase, onStage: true))
      #expect(shown.stage != .picture)
      #expect(shown.columns == .page)
      #expect(shown.isOnStage)
    }
  }

  @Test("the list brought back over one visit's picture is away again for the next visit's picture")
  func listBroughtBackGoesWithItsVisit() {
    let broughtBack = MobileColumnsChoice(made: .both, onStage: 1)
    let first = state([studio], chosen: chosen, visit: visit(.connected(watching), serial: 1), columns: broughtBack)
    #expect(first.columns == .both)
    let next = state([studio], chosen: chosen, visit: visit(.connected(watching), serial: 2), columns: broughtBack)
    #expect(next.columns == .page)
  }

  @Test("Add a Device chosen over a visit's picture shows the page for adding a Mac, with the list beside it")
  func addOverVisitShowsAddPage() {
    let picture = visit(.connected(watching))
    let onStage = state([studio], chosen: chosen, visit: picture)
    let shown = state([studio], chosen: .add, visit: picture, aside: picture.serial)
    guard case .add = shown.stage else {
      Issue.record("the add page didn't show")
      return
    }
    #expect(shown.selected == .add)
    #expect(shown.bar == nil)
    #expect(shown.keys == nil)
    #expect(!shown.isOnStage)
    #expect(shown.columns == .both)
    #expect(shown.picture != nil)
    #expect(shown.home == onStage.home)
  }

  @Test("another Mac's page chosen over a visit's picture shows that page, the visit going on behind it")
  func anotherPageOverVisit() {
    let work = ListedMac(
      id: "Work.local",
      name: "Work",
      address: "Work.local",
      online: true,
      sharing: true,
      otherKey: false
    )
    let picture = visit(.connected(watching))
    let shown = state([studio, work], chosen: .mac(choiceID: work.choiceID), visit: picture, aside: picture.serial)
    #expect(page(shown)?.page.name == "Work")
    #expect(shown.selected == .mac(work.id))
    #expect(!shown.isOnStage)
    #expect(shown.picture != nil)
  }

  @Test("the visited Mac chosen again after stepping aside shows its picture with the window")
  func visitedRowReturnsToVisit() {
    let picture = visit(.connected(watching))
    let shown = state([studio], chosen: chosen, visit: picture, aside: picture.serial)
    #expect(shown.stage == .picture)
    #expect(shown.isOnStage)
    #expect(shown.columns == .page)
    #expect(shown.selected == .mac(studio.id))
  }

  @Test("a typed visit stepped aside from shows the page for adding a Mac, not the visit")
  func typedVisitSteppedAside() {
    let picture = visit(.connected(watching), typed: true)
    let shown = state([studio], chosen: .add, visit: picture, aside: picture.serial)
    guard case .add = shown.stage else {
      Issue.record("the add page didn't show")
      return
    }
    #expect(shown.bar == nil)
  }

  @Test("a visit whose Mac has no row stays on the page for adding a Mac, as nothing else leads back to it")
  func unlistedVisitKeepsAddPage() {
    let picture = visit(.connected(watching), typed: true)
    let shown = state([], chosen: .add, visit: picture, aside: picture.serial)
    #expect(shown.stage == .picture)
    #expect(shown.isOnStage)
  }

  @Test("stepping aside from an earlier visit leaves the next visit's picture the window")
  func asideGoesWithItsVisit() {
    let shown = state([studio], chosen: .add, visit: visit(.connected(watching), serial: 2), aside: 1)
    #expect(shown.stage == .picture)
    #expect(shown.isOnStage)
  }

  @Test("the picture's overlay keeps the visit's note about control, and the bar offers Control")
  func overlayKeepsControlNote() throws {
    var watchOnly = watching
    watchOnly.control = .watchOnly
    let shown = state([studio], chosen: chosen, visit: visit(.connected(watchOnly)))
    #expect(shown.stage == .picture)
    #expect(try #require(shown.picture).chrome.note == ViewerWords.watchOnly("Studio"))
    let offered = state([studio], chosen: chosen, visit: visit(.connected(watching)))
    #expect(offered.bar?.controls?.canControl == true)
  }

  @Test("control beginning puts no note over the picture, but the lesson's shows while the stage holds it")
  func noNoteAsControlBegins() throws {
    let visit = visit(.connected(watching), keys: "⌘ /", mode: .controlling)
    let noted = StageLines(noteShown: true)
    for last in [LastInput.touch, .keyOrClick] {
      let begun = state([studio], chosen: chosen, visit: visit, lines: noted, last: last)
      #expect(try #require(begun.picture).showsControlNote == false)
    }
    let practising = state([studio], chosen: chosen, visit: visit, lines: noted, trackpadRoom: true, lesson: .scroll)
    let picture = try #require(practising.picture)
    #expect(picture.showsControlNote)
    #expect(picture.chrome.controlNote.lead == MobileWords.lessonNote("Studio"))
    let read = state([studio], chosen: chosen, visit: visit, trackpadRoom: true, lesson: .scroll)
    #expect(try #require(read.picture).showsControlNote == false)
  }

  @Test("the watching card takes the control hint's place, and no line says how to take control once it began")
  func cardTakesTheHintsPlace() throws {
    let visit = visit(.connected(watching), keys: "⌘ /")
    let watched = try #require(state([studio], chosen: chosen, visit: visit).picture)
    #expect(watched.watching != nil)
    #expect(watched.hint == nil)
    let touched = try #require(state([studio], chosen: chosen, visit: visit, last: .touch).picture)
    #expect(touched.hint == nil)
    let taken = self.visit(.connected(watching), keys: "⌘ /", mode: .controlling)
    let controlled = try #require(state([studio], chosen: chosen, visit: taken).picture)
    #expect(controlled.watching == nil)
    #expect(controlled.hint == nil)
  }

  @Test("once ⌘Tab went to this device, the line says the keys that switch the Mac's apps, and plays again")
  func hintSaysTheSwitch() throws {
    let lines = StageLines(switchLine: .appSwitcher, plays: 1)
    let shown = state(
      [studio],
      chosen: chosen,
      visit: visit(.connected(watching)),
      lines: lines
    )
    let hint = ControlHintState(keys: "⌥ ⇥", words: MobileWords.switchesApps("Studio"), visit: 1, plays: 1)
    #expect(try #require(shown.picture).hint == hint)
  }

  @Test("the line about the keys that switch the Mac's apps shows on a Mac that opened controlled")
  func switchLineWhereItOpenedControlled() throws {
    let visit = visit(.connected(watching), mode: .controlling, startedControlled: true)
    let line = StageLines(switchLine: .appSwitcher, plays: 1)
    let shown = [StageLines(), line].map { state([studio], chosen: chosen, visit: visit, lines: $0) }
    #expect(shown.map(\.picture?.hint?.keys) == [nil, "⌥ ⇥"])
  }

  @Test("the trackpad's lesson shows its step while the room is a trackpad, naming the Mac, and never off it")
  func lessonShowsOnTheTrackpad() throws {
    let visit = visit(.connected(watching), mode: .controlling)
    let shown = state([studio], chosen: chosen, visit: visit, trackpadRoom: true, lesson: .scroll)
    let picture = try #require(shown.picture)
    let lesson = try #require(picture.lesson)
    #expect(lesson == TrackpadLessonPresenter.state(.scroll, mac: "Studio"))
    #expect(lesson.note == MobileWords.lessonNote("Studio"))
    let touch = state([studio], chosen: chosen, visit: visit, lesson: .scroll)
    #expect(try #require(touch.picture).lesson == nil)
  }

  @Test("the pad says the lock holds its drag only while it does")
  func padSaysTheLock() throws {
    let visit = visit(.connected(watching), mode: .controlling)
    let locked = state([studio], chosen: chosen, visit: visit, trackpadRoom: true, padLocked: true)
    let free = state([studio], chosen: chosen, visit: visit, trackpadRoom: true)
    #expect(try #require(locked.picture).padNote == "Dragging · Tap to drop")
    #expect(try #require(free.picture).padNote == nil)
  }

  @Test("the gesture tip shows in the control note's place, with no key")
  func gestureTip() throws {
    let lines = StageLines(gestureTip: true)
    let shown = state([studio], chosen: chosen, visit: visit(.connected(watching)), lines: lines)
    let picture = try #require(shown.picture)
    #expect(picture.showsControlNote)
    #expect(picture.chrome.controlNote == ControlNote(lead: MobileWords.gestureTip, keys: nil, tail: nil))
  }

  @Test("while watching a Mac this device may control, Take Control stands where the row's cards will, and can bounce")
  func watchingBar() throws {
    let cards = KeyRowCards(left: [.escape], middle: [.command, .shift], right: [.more, .keyboard])
    let visit = visit(.connected(watching), keys: "⌘ /", pulse: 2)
    let shown = state([studio], chosen: chosen, visit: visit, rowCards: cards)
    let bar = WatchingBarState(
      note: MobileWords.touchesStay,
      padTitle: MobileWords.yourTrackpad,
      padLine: MobileWords.takeToUse,
      take: MenuBarWords.takeControl,
      cards: cards,
      actions: "Actions",
      pulse: 2
    )
    #expect(try #require(shown.picture).watching == bar)
  }

  @Test("the watching bar stands where the row will, with the person's keys and no Keyboard key with a keyboard")
  func watchingBarCards() throws {
    let placed = KeyRowArrangement(left: [.palette], middle: [.tab, .escape], more: [], arrows: false)
    let choice = KeyRowChoice(arrangement: placed)
    let typed = KeyRowCapPresenter.cards(choice, hardwareKeyboard: true)
    let left: [KeyRowKey] = [.palette, .talk]
    #expect(typed == KeyRowCards(left: left, middle: [.tab, .escape], right: [.more], shortcuts: [.allKeys]))
    let row = KeyRowCapPresenter.state(KeyRowDisplay(), choice: choice, isEnabled: true, hardwareKeyboard: true)
    #expect(row.cards == typed)
    let shown = state([studio], chosen: chosen, visit: visit(.connected(watching)), rowCards: typed)
    #expect(try #require(shown.picture).watching?.cards == typed)
  }

  @Test("the watching bar goes as control begins, and never shows for a Mac that lets this device only watch")
  func noWatchingBar() throws {
    let controlling = state([studio], chosen: chosen, visit: visit(.connected(watching), mode: .controlling))
    #expect(try #require(controlling.picture).watching == nil)
    var watchOnly = watching
    watchOnly.control = .watchOnly
    let watched = state([studio], chosen: chosen, visit: visit(.connected(watchOnly)))
    #expect(try #require(watched.picture).watching == nil)
  }

  @Test("Take Control shows the control shortcut once a hardware keyboard or pointer was used, and not after a touch")
  func watchingBarKeys() throws {
    let visit = visit(.connected(watching), keys: "⌘ /")
    let clicked = state([studio], chosen: chosen, visit: visit, last: .keyOrClick)
    #expect(try #require(clicked.picture).watching?.keys == "⌘ /")
    let touched = state([studio], chosen: chosen, visit: visit, last: .touch)
    #expect(try #require(touched.picture).watching?.keys == nil)
  }

  @Test("no line plays at the picture's foot while the Mac lets this device only watch")
  func noHintWhileWatchOnly() throws {
    var watchOnly = watching
    watchOnly.control = .watchOnly
    let shown = state([studio], chosen: chosen, visit: visit(.connected(watchOnly)))
    #expect(try #require(shown.picture).hint == nil)
  }
}
