import EchoFront
import EchoLink
import EchoUI
import Foundation

/// The window on iOS, from the look, the visit and the person's choice. The home lists the Macs (``HomePresenter``),
/// and a Mac's page starts from the one every front end draws (``MacPagePresenter``), in the name and icon chosen for
/// it. This device renames and forgets a paired Mac from the foot of its page or from its row's menu, and its page says
/// when it was last opened, its address and how fingers point on it; a Mac not paired has none of these. A paired Mac
/// out of reach with no route kept has, in place of its page's note, a note of its own: how to reach it away from its
/// network, over the button that adds it by its Tailscale name, and first, while it is, that Local Network is off for
/// Echo. The page for adding a Mac says so too then, with Open Settings, and so does the end of a visit to a Mac it
/// hid. A look that found no Mac on this network, or only Macs already paired, shows no section for them. A
/// visit to a Mac no look lists, or one opened by the name typed or begun by a scan, shows on the page for adding a
/// Mac. The sheet for adding a Mac, up as ``ScanSheetRule`` says, holds that page's ways under the camera where the
/// device can scan, or why Echo can't use the camera in its place, says over the camera how to scan or what was wrong
/// with the last read, then waits on the Mac just scanned. A visit's picture takes the shown display's shape, under
/// what the Mac's window draws over its own, and has the whole window from its first picture until the visit ends, also
/// while a lock or a reconnect stands in its place: the list of Macs is away until the person brings it back. Add a
/// Device or another Mac's page chosen meanwhile shows in its place, the list beside it, while the visit goes on
/// behind, its picture kept and its card still first on the home, until the person shows it again. Over the picture, as
/// on a Mac, the control note shows as control first begins, and a line at its foot says the control shortcut as the
/// picture first arrives, or, once ⌘Tab or ⌘Space went to this device, the keys that send them to the Mac. Both talk as
/// the person last worked: to a finger they say to tap Control or Watch, with no key; and once ever, just after the
/// note, the tip about the Mac trackpad's gestures takes its place. The keys row shows at the foot of the picture's
/// room only while the picture does, and the picture rises clear of a keyboard as the stage says. With no tunnel up a
/// route kept leads nowhere, so the page of a Mac with one says that Local Network is off too. While the introduction
/// shows (``MobileIntroductionPresenter``) nothing stands on the page or in its bar under it, also as a visit pairs
/// there.
enum MobilePresenter {
  static let download = URL(string: "https://echotail.net")

  /// The window.
  ///
  /// - Parameters:
  ///   - directory: The Macs listed and paired, what their pages say and the names shown, and what is read.
  ///   - selection: What the person chose: the row, the page stepped aside to, the Mac changed, the scan sheet.
  ///   - visit: The visit as it shows, until it is left.
  ///   - picture: What the stage knows of the visit's picture now.
  ///   - overlays: What stands over the window and the picture: Settings, Help, the saving card, the keys row, the
  ///     strip and the View menu's items.
  ///   - preferences: This device's name, the pad's corner, the keys row's cards, how fingers point on each Mac, and
  ///     whether a Mac opens controlled.
  ///   - introduction: What the introduction's page goes by, while one shows; nil otherwise.
  /// - Returns: What the window draws.
  static func state(
    directory: DirectoryFacts,
    selection: SelectionFacts,
    visit: VisitShown?,
    picture: PictureFacts,
    overlays: OverlayFacts,
    preferences: PreferenceFacts,
    introduction: MobileIntroductionFacts? = nil
  ) -> MobileMainState {
    // A visit to a Mac that Local Network hid says so on the introduction's page as on the window's own.
    let isHidden = visit.map(directory.localNetworkHid) ?? false
    var introducing = introduction
    if isHidden, let ending = visit?.chrome.message {
      introducing?.visit?.chrome.message = blamingLocalNetwork(ending)
    }
    let introduction = introducing.flatMap(MobileIntroductionPresenter.state)
    let macs = directory.macs
    let paired = directory.paired
    let facts = directory.pages
    let looks = directory.looks
    let chosen = selection.chosen
    let hasKey = directory.hasKey
    let ownName = preferences.ownName
    let naming = paired.isEmpty ? preferences.name ?? "" : nil
    let editor = selection.editing.flatMap { MacEditorPresenter.state($0, in: macs, here: facts.here) }
    // The visited Mac is found among the rows once, and its row and whether it is listed follow from it.
    let visited = visit?.listed(in: macs)
    let visitRow = visit?.row(of: visited)
    let live = visit?.ended == false ? visitRow : nil
    // Until the visit has a page of its own its Mac is still being opened, so its page doesn't change for the moment a
    // quick connect takes.
    let visitPage = visit?.page
    let (opening, visiting) = visit?.letIn == true && visitPage != nil ? (nil, live) : (live, nil)
    let rows = MacRowPresenter.rows(macs, looks: looks, opening: opening, visiting: visiting)
    let forgets = forgets(macs, paired: paired, looks: looks, here: facts.here)
    // Where every Mac opens controlled, a tap does what Take Control would, so it isn't offered beside it.
    let controllable =
      preferences.startsInControl ? [] : controllable(rows, opening: opening, visiting: visiting)
    // A visit whose picture has the stage keeps its Mac chosen until it is left, or until the person steps aside from
    // it to another page; with no Mac paired or chosen, nothing is, and the page says how to add the first one.
    // The page for adding a Mac is chosen for a visit begun in that sheet that no look lists yet, and while the choice
    // is the Mac of a visit no look lists, as once Pair Again forgot the key its row was listed by: that visit shows
    // there, not on the first Mac's page.
    let hasPaired = !paired.isEmpty
    let steppedAside =
      visit?
      .isSteppedAside(selection.aside, chosen: chosen, visited: visited, in: macs, hasPaired: hasPaired) == true
    let isOnStage = visit?.onStage == true && !steppedAside
    let onStage = isOnStage ? visitRow.map(SidebarItem.mac) : nil
    let unlisted = visit != nil && visited == nil
    let choseUnlisted = unlisted && chosen == visit.map { .mac(choiceID: $0.choiceID) }
    // Until the paired Macs are read, as when iOS made the window again, no row is chosen: the first page shown is
    // the one the person chose.
    let reading = hasKey && !directory.pairedRead
    let shows = Chosen.page(chosen, in: macs, hasPaired: hasPaired) ?? live.map(SidebarItem.mac)
    let selected = reading ? nil : onStage ?? (choseUnlisted ? .add : shows)
    var bar: HeaderState?
    var visitStage: MobileStageState?
    // A visit to a Mac no look lists, or one opened by the name typed or begun by a scan, shows where it was asked
    // for, also once a look lists its Mac while it pairs, unless the person stepped aside from it to that page.
    let adds = visit?.typed == true || visit?.scanned == true
    let asked = !steppedAside && (adds || unlisted)
    let showsVisit = selected == visitRow.map(SidebarItem.mac) || (selected == .add && asked)
    if introduction == nil, showsVisit, let page = visitPage {
      (bar, visitStage) = Self.shown(page.0, page.1)
    }
    if isHidden, case .message(let ending) = visitStage {
      visitStage = .message(blamingLocalNetwork(ending))
    }
    // The first moments of a first pairing, by a name typed or a code scanned, say nothing yet: the welcome stays.
    let firstBegins = !hasPaired && visit != nil && visitPage == nil
    // One a visit found nobody at isn't on the introduction's page, nor in the sheet over it.
    let unpaired = rows.filter { $0.mac.pairedKey == nil && (introduction == nil || $0.mac.sharing == true) }
      .map(\.row)
    let seenAs = naming.map { typed in
      let name = MacName.chosen(typed, own: ownName) ?? ownName
      return SeenAsState(title: MobileWords.ownName(facts.here), name: name)
    }
    let localNetwork = localNetworkNote(directory)
    let adding = addPage(
      unpaired,
      routes: facts.routes,
      looking: directory.looking,
      seenAs: seenAs,
      camera: selection.scan.camera,
      localNetwork: localNetwork,
      typed: selection.typed,
      here: facts.here
    )
    let stage: MobileStageState
    if !hasKey {
      stage = .message(ViewerMessage(title: MobileWords.cantStart, body: MobileWords.keyUnreadable(facts.here)))
    } else if reading || introduction != nil {
      stage = .ground
    } else if let visitStage {
      stage = visitStage
    } else if case .mac(let id) = selected, let listed = rows.first(where: { $0.mac.id == id }) {
      let (mac, row) = (listed.mac, listed.row)
      let field = naming.map {
        nameField(MobileWords.seesAs(row.name, here: facts.here), text: $0, placeholder: ownName)
      }
      let availability = MacAvailability.of(mac, opening: opening == mac.id, visiting: visiting == mac.id)
      var shown = page(
        mac,
        row: row,
        facts: facts,
        opening: opening,
        visiting: visiting,
        controls: preferences.startsInControl,
        editor: editor
      )
      shown.steps = availability == .notSharing ? HomeWords.turnOnSharing(row.name) : []
      shown.control = controllable.contains(mac.id) ? HomeWords.openControlling : nil
      // It stays while the Mac is asked once more, so the page doesn't change under the finger for a moment.
      shown.otherKey = mac.otherKey && visiting != mac.id ? otherKeyNote : nil
      shown.naming = field
      if let localNetwork, mac.isOutOfReach, directory.needsLocalNetwork(mac.choiceID) {
        // What keeps it out of reach is known, so nothing is asked of the device there.
        (shown.localNetwork, shown.page.note) = (localNetwork, nil)
        shown.localNetwork?.isPrimary = true
      }
      if mac.isOutOfReach, mac.pairedKey != nil, !directory.hasRoute(to: mac.choiceID) {
        shown.away = AwayNoteState(
          title: MobileWords.awayFromHome,
          detail: MobileWords.needsTailscale,
          addByName: MobileWords.addByName
        )
      }
      // A paired Mac's facts are the page's, drawn in iOS's own group with Pointing.
      if var forget = forgets[mac.id] {
        shown.facts = shown.page.facts.map { shared in
          MacFactsState(
            id: mac.choiceID,
            lastOpened: shared.lastOpened,
            opened: shared.opened,
            address: shared.address,
            reachedAt: shared.reachedAt,
            pointing: MobileSettingsPresenter.pointingMenu(picked: preferences.picks[mac.choiceID])
          )
        }
        forget.title = MobileWords.forgetMac
        shown.links = MacLinksState(
          rename: MobileWords.renameMac,
          forget: forget,
          failure: selection.forgetFailed.flatMap { $0.id == mac.choiceID ? $0.why : nil }
        )
      }
      shown.page.facts = nil
      stage = .mac(shown)
    } else if selected == .add, !firstBegins {
      stage = .add(adding)
    } else {
      stage = .welcome
    }
    let savingCard = overlays.savingOpen && bar?.saving != nil ? visit?.chrome.savingCard : nil
    var shownPicture = visit.map { MobilePicturePresenter.state($0, facts: picture, preferences: preferences) }
    // The open card says that note's news, and more.
    if savingCard != nil, visit?.chrome.noteSaysHeat == true {
      shownPicture?.chrome.note = nil
    }
    let fullScreen =
      stage == .picture
      ? FullScreenPresenter.state(
        overlays.fullScreen,
        keys: overlays.keys,
        watches: shownPicture?.watching != nil
      ) : nil
    return MobileMainState(
      home: HomePresenter.state(
        macs: rows,
        visit: visit,
        visitRow: visitRow,
        directory: directory,
        menu: MacRowMenuState(
          openControlling: HomeWords.openControlling,
          controllable: controllable,
          rename: MobileWords.rename,
          details: HomeWords.details,
          forgets: forgets
        ),
        controls: preferences.startsInControl,
        editor: editor,
        camera: selection.scan.camera
      ),
      // A visit begun from a row since gone adds no Mac, so the list beside it stays whole.
      selected: selected == .add && visitStage != nil && !adds ? nil : selected,
      stage: stage,
      bar: bar,
      picture: shownPicture,
      isOnStage: isOnStage,
      // With no key the home has nothing to list, so the page that says why is the one in front.
      front: hasKey ? selection.front : .page,
      columns: fullScreen != nil
        ? .page
        : selection.columns.columns(
          onStage: MobileColumnsChoice.onStage(visit, steppedAside: steppedAside, introducing: introduction != nil)
        ),
      fullScreen: fullScreen,
      settings: overlays.settings,
      keys: stage == .picture ? overlays.keys : nil,
      strip: stage == .picture ? overlays.strip : nil,
      windowItems: visit == nil
        ? nil
        : WindowItems.beside(overlays.windowItems, keys: stage == .picture ? overlays.keys : nil),
      gestures: overlays.gestures,
      savingCard: savingCard,
      scan: selection.scan.isUp ? scanSheet(selection.scan, page: adding, visit: visit, here: facts.here) : nil,
      palette: overlays.palette,
      introduction: introduction
    )
  }

  /// That Local Network is off for Echo, with the way to turn it on.
  ///
  /// - Parameter directory: What is known of the Macs.
  /// - Returns: The note; nil while it isn't off.
  static func localNetworkNote(_ directory: DirectoryFacts) -> LocalNetworkNoteState? {
    guard directory.localNetworkOff else {
      return nil
    }
    return LocalNetworkNoteState(text: MobileWords.localNetworkOff, openSettings: MobileWords.openSettings)
  }

  /// What the scan sheet says over the camera in the place of how to scan: that the system took the camera away, or
  /// what was wrong with a read that wasn't a code to act on.
  ///
  /// - Parameters:
  ///   - refused: The last read that wasn't a code to act on, while the sheet says so.
  ///   - interrupted: Whether the system took the camera away.
  /// - Returns: The words; nil for none, or for a code to act on.
  static func scanNote(_ refused: ScanRead?, interrupted: Bool) -> String? {
    guard !interrupted else {
      return MobileWords.cameraInterrupted
    }
    return switch refused {
    case .notEcho: MobileWords.notEchoCode
    case .newer: MobileWords.newerCode
    case .open, .pair, nil: nil
    }
  }

  // The sheet for adding a Mac: how to scan, or what was wrong with the last read, and the camera where it can scan,
  // then the other ways, as the page for adding a Mac has them; and, while it waits on the Mac just scanned, what
  // was scanned and where that Mac's visit stands: connecting until the Mac has the code's proof, then waiting for
  // Allow there.
  private static func scanSheet(
    _ scan: ScanFacts,
    page: AddMacPageState,
    visit: VisitShown?,
    here: Here
  ) -> ScanSheetState {
    let wait = scan.waitsFor.map { name in
      let asks = visit?.scanned == true && visit?.chrome.message?.isBusy == false
      return ScanWaitState(
        scanned: MobileWords.scannedMac(name),
        mac: (visit?.icon ?? .laptop).symbol,
        device: (here.inHand.ownIcon ?? .iPad).symbol,
        title: asks ? ViewerWords.allowTitle(name, here: here) : MobileWords.connectingTo(name),
        detail: asks ? MobileWords.sheetAsks(here) : nil,
        waiting: ViewerWords.waitingTitle(name),
        cancel: MobileWords.cancel
      )
    }
    return ScanSheetState(
      title: scan.scansAlone ? MobileWords.scanTitle : MacWords.addMacTitle,
      close: MobileWords.closeScan,
      camera: scan.showsCamera,
      aim: MobileWords.scanAim,
      note: scanNote(scan.refused, interrupted: scan.interrupted),
      typeName: scan.keepsCamera ? MobileWords.typeName : nil,
      nameAsks: scan.nameAsks,
      page: page,
      wait: wait
    )
  }

  // On the page for adding a Mac where the device can scan: the row that opens the camera; or, while the camera can't
  // scan, why in its place, with Open Settings where the person said no and can say yes there.
  private static func scanOffer(_ camera: CameraAccess?, here: Here) -> AddMacScanState? {
    guard let camera else {
      return nil
    }
    return AddMacScanState(
      scan: MobileWords.scanItsCode,
      note: MobileWords.cameraNote(camera, here: here),
      openSettings: camera == .denied ? MobileWords.openSettings : nil
    )
  }

  // The paired Macs a tap would open to watch, by their rows' ids, one that didn't answer a look too, and one being
  // opened: what offers it stays in place beside Watch, never gone from under a thumb as a look ends. Not one that
  // answered with another key, which the visit only explains, nor one with no address to try.
  private static func controllable(_ rows: [ListedRow], opening: String?, visiting: String?) -> Set<String> {
    let there = rows.map(\.mac)
      .filter { mac in
        let tap = HomeTap.of(mac, opening: opening == mac.id, visiting: false, hasPaired: true)
        let opens = tap == .open || tap == .busy
        return opens && mac.pairedKey != nil && visiting != mac.id && !mac.otherKey && mac.address != nil
      }
    return Set(there.map(\.id))
  }

  // Forget for each paired Mac listed, by its row's id.
  private static func forgets(
    _ macs: [ListedMac],
    paired: [PairedMac],
    looks: MacLooks,
    here: Here
  ) -> [String: MacForgetState] {
    var forgets: [String: MacForgetState] = [:]
    for mac in macs {
      if let known = paired.first(where: { $0.key == mac.pairedKey }) {
        forgets[mac.id] = forget(known, looks: looks, here: here)
      }
    }
    return forgets
  }

  /// Forget for a paired Mac, as its row's menu says it and its page asks it, by the name shown.
  ///
  /// - Parameters:
  ///   - mac: The Mac.
  ///   - looks: The names and icons shown.
  ///   - here: The device, which the question asks to be removed on the Mac too.
  /// - Returns: Forget, with what it asks and sends.
  static func forget(_ mac: PairedMac, looks: MacLooks, here: Here) -> MacForgetState {
    let name = looks.look(of: mac)
      .shownName(own: mac.name)
      .inSentence
    return MacForgetState(
      title: MacWords.forget,
      question: MacWords.forgetQuestion(name),
      detail: MobileWords.forgetDetail(name, here: here),
      confirm: MacWords.forget,
      event: .forgetOpened(mac.choiceID)
    )
  }

  // A Mac's page as iOS draws it: no badge on its corner and no pencil by its name, as the line under the name says its
  // state with its row's dot, and how a sharing Mac is reached; the editor of its name and icon opens from the foot of
  // the page. When it was last opened is among its facts, not a note under Open. Its button for a Mac that is away or
  // not sharing tries it again, or says Switch while another Mac is open here, which it leaves, and its line or its
  // steps say what may help; it is off only where no address is known.
  private static func page(
    _ mac: ListedMac,
    row: PanelMac,
    facts: PageFacts,
    opening: String?,
    visiting: String?,
    controls: Bool,
    editor: MacEditorState?
  ) -> MobileMacPageState {
    let route = row.dot == .live ? facts.routes[mac.id] : nil
    var page = MacPagePresenter.page(
      mac,
      row: row,
      facts: facts,
      opening: opening,
      edit: nil,
      editor: editor,
      saysOpened: false,
      status: .line(HomeWords.line(row.detail, then: route.map(HomeWords.reachedInWords)))
    )
    // While another Mac is open here, opening this one leaves it, as its row says. One never paired pairs, as its row
    // on the home says.
    let pairs = mac.pairedKey == nil && visiting != mac.id
    let opens = HomeWords.opens(row.name, controls: controls)
    var (symbol, spoken): (String?, String?) = (nil, nil)
    let tryAgain = visiting == nil ? HomeWords.tryAgain : row.open
    switch MacAvailability.of(mac, opening: opening == mac.id, visiting: visiting == mac.id) {
    case .offline:
      page.line = MacWords.offlineHint
      (page.open, page.canOpen) = mac.address == nil ? (MobileWords.offlineButton, false) : (tryAgain, true)
    case .outOfReach:
      (page.line, page.open) = (MobileWords.cantReachHere, tryAgain)
    case .notSharing:
      (page.line, page.open, page.canOpen) = (MacWords.sharingOff, tryAgain, true)
    case .otherKey:
      page.line = MobileWords.mayNotBePaired
    case .opening, .visiting, .sharing, .unknown:
      if pairs {
        (page.open, spoken) = (MobileWords.pair, MobileWords.pairWith(row.name.inSentence))
      } else if visiting == nil {
        (page.open, spoken, symbol) = (opens.words, opens.spoken, opens.symbol)
      } else {
        page.open = row.open
      }
    }
    return MobileMacPageState(page: page, openSymbol: symbol, openSpoken: spoken)
  }

  // What the page of a Mac that answered with another key says in its button's place.
  private static var otherKeyNote: OtherKeyNoteState {
    OtherKeyNoteState(
      detail: MobileWords.otherKeyDetail,
      pairAgain: MobileWords.pairAgain
    )
  }

  // The field for this device's name, under what it is for.
  private static func nameField(_ label: String, text: String, placeholder: String) -> NameFieldState {
    NameFieldState(label: label, text: text, placeholder: placeholder)
  }

  // The visit's bar and stage as iOS draws them. The bar names the visit and is the one place that leaves it: once it
  // ended Close is the bar's, where no way back is beside it, and the page has none. Its controls are the Mac's.
  private static func shown(_ header: HeaderState, _ stage: StageState) -> (HeaderState, MobileStageState?) {
    var header = header
    switch stage {
    case .connecting(let message):
      return (header, .connecting(message))
    case .message(let message):
      let (page, close) = message.asPage
      header.close = close
      return (header, .message(page))
    case .picture:
      return (header, .picture)
    case .reading, .mac, .pair:
      return (header, nil)
    }
  }

  // How a visit to a Mac that Local Network hid ended: that it is off for Echo, in the place of what to check on the
  // Mac, over Open Settings, and under it Try Again, or Close on the introduction's page, which has no bar for it.
  private static func blamingLocalNetwork(_ ending: ViewerMessage) -> ViewerMessage {
    var message = ending
    message.body = MobileWords.localNetworkOff
    message.secondary = ending.secondary ?? ending.action.map { ViewerAction(title: $0.title, event: $0.event) }
    message.action = ViewerAction(title: MobileWords.openSettings, event: .openSystemSettings, isDefault: true)
    return message
  }

  // The page for adding a Mac: that Local Network is off for Echo, when a look found it so; the Macs found that this
  // device isn't paired with, under where they were found, a title only while one is, or that a look is under way or
  // found none; the field for a Mac's Tailscale name, with Pair once what is typed is a name or an address, or what to
  // type once it can't be one, and the way to scan where the device can; what Macs will see this device as, until it
  // first pairs; and where to get Echo for the Mac.
  private static func addPage(
    _ found: [PanelMac],
    routes: [String: MacRoute],
    looking: Bool,
    seenAs: SeenAsState?,
    camera: CameraAccess?,
    localNetwork: LocalNetworkNoteState?,
    typed: String,
    here: Here
  ) -> AddMacPageState {
    let none = AddMacNoneState(
      title: looking ? MacWords.lookingForMacs : MobileWords.noneFound,
      detail: MobileWords.turnOnThere
    )
    return AddMacPageState(
      title: MacWords.addMacTitle,
      scan: scanOffer(camera, here: here),
      seenAs: seenAs,
      groups: foundGroups(found, routes: routes),
      none: found.isEmpty && localNetwork == nil ? none : nil,
      pair: MobileWords.pair,
      localNetwork: localNetwork,
      tailscale: MobileWords.tailscaleName,
      tailscaleExample: MobileWords.tailscaleExample,
      typed: typed,
      canPairTyped: TypedAddress.address(typed) != nil,
      typeHelp: MobileWords.typeHelp,
      needsTypeHelp: !TypedAddress.isBegun(by: typed),
      before: MobileWords.beforeYouPair,
      getEcho: MobileWords.getEcho,
      site: download?.host() ?? "",
      share: MobileWords.share,
      link: download
    )
  }

  // The Macs found, in a group for where they were found: those on the tailnet under "On Tailscale", the rest under
  // "On this network". A group with none isn't there. One that can be paired with says "Not paired", as on the home;
  // one that can't keeps what its row says, which is why.
  private static func foundGroups(_ found: [PanelMac], routes: [String: MacRoute]) -> [AddMacGroupState] {
    let rows = found.map { mac in
      mac.canOpen ? notPaired(mac) : mac
    }
    let onTailnet = rows.filter { routes[$0.id] == .tailnet }
    let onNetwork = rows.filter { routes[$0.id] != .tailnet }
    let groups = [
      AddMacGroupState(title: MacWords.onThisNetwork, macs: onNetwork),
      AddMacGroupState(title: MobileWords.onTailscale, macs: onTailnet),
    ]
    return groups.filter { !$0.macs.isEmpty }
  }

  private static func notPaired(_ mac: PanelMac) -> PanelMac {
    var row = mac
    row.detail = HomeWords.notPaired
    row.dot = nil
    return row
  }
}
