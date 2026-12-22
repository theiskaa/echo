import EchoFront
import EchoLink
import EchoUI
import Foundation

/// The window on iOS, from the look, the visit and the person's choice. The home lists the Macs (``HomePresenter``),
/// and a Mac's page starts from the one every front end draws (``MacPagePresenter``), in the name and icon chosen for
/// it. This device renames and forgets a paired Mac from the foot of its page, from its row's menu, or from its page in
/// Settings, and its page says when it was last opened, its address and how fingers point on it; a Mac not paired has
/// none of these. A paired Mac out of reach with no route kept has, in place of its page's note, a note of
/// its own: how to reach it away from its network, over the button that adds it by its Tailscale name. A look that
/// found Local Network off for Echo says so, with Open Settings; one that found no Mac on this network, or only Macs
/// already paired, shows no section for them. A visit to a Mac no look lists, or one opened by the name typed or
/// begun by a scan, shows on the page for adding a Mac. The sheet for adding a Mac, up as ``ScanSheetRule`` says,
/// holds that page's ways under the camera where the device can scan, or why Echo can't use the camera in its place,
/// says under the camera how to scan or what was wrong with the last read, then waits on the Mac just scanned. A
/// visit's picture takes the shown display's shape, under what the Mac's window draws over its own, and has the whole
/// window from its first picture until the visit ends, also while a lock or a reconnect stands in its place: the list
/// of Macs is away until the person brings it back. Add a Mac or another Mac's page chosen meanwhile shows in its
/// place, the list beside it, while the visit goes on behind, its picture kept and its card still first on the home,
/// until the person shows it again. Over the
/// picture, as on a Mac, the control note shows as control first begins, and a line at its foot says the control
/// shortcut as the picture first arrives, or, once ⌘Tab or ⌘Space went to this device, the keys that send them to the
/// Mac. Both talk as the person last worked: to a finger they say to tap Control or Watch, with no key; and once ever,
/// just after the note, the tip about the Mac trackpad's gestures takes its place. The keys row shows at the foot of
/// the picture's room only while the picture does, and the picture rises clear of a keyboard as the stage says.
enum MobilePresenter {
  private static let download = URL(string: "https://echotail.net")

  /// The window.
  ///
  /// - Parameters:
  ///   - directory: The Macs listed and paired, what their pages say and the names shown, and what is read.
  ///   - selection: What the person chose: the row, the page stepped aside to, the Mac changed, the scan sheet.
  ///   - visit: The visit as it shows, until it is left.
  ///   - picture: What the stage knows of the visit's picture now.
  ///   - overlays: What stands over the window and the picture: Settings, Help, the saving card, the keys row, the
  ///     strip and the View menu's items.
  ///   - preferences: This device's name, the pad's corner, the keys row's cards and how fingers point on each Mac.
  /// - Returns: What the window draws.
  static func state(
    directory: DirectoryFacts,
    selection: SelectionFacts,
    visit: VisitShown?,
    picture: PictureFacts,
    overlays: OverlayFacts,
    preferences: PreferenceFacts
  ) -> MobileMainState {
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
    let (opening, visiting) = visit?.letIn == true ? (nil, live) : (live, nil)
    let rows = MacRowPresenter.rows(macs, looks: looks, opening: opening, visiting: visiting)
    let remembered = remembered(macs, paired: paired, looks: looks, here: facts.here)
    // A visit whose picture has the stage keeps its Mac chosen until it is left, or until the person steps aside from
    // it to another page; with no Mac to choose nothing is chosen and the page is bare, as a Mac is added in its sheet.
    // The page for adding a Mac is chosen for a visit begun in that sheet that no look lists yet, and while the choice
    // is the Mac of a visit no look lists, as once Pair Again forgot the key its row was listed by: that visit shows
    // there, not on the first Mac's page.
    let steppedAside = visit?.isSteppedAside(selection.aside, chosen: chosen, visited: visited, in: macs) == true
    let isOnStage = visit?.onStage == true && !steppedAside
    let onStage = isOnStage ? visitRow.map(SidebarItem.mac) : nil
    let unlisted = visit != nil && visited == nil
    let choseUnlisted = unlisted && chosen == visit.map { .mac(choiceID: $0.choiceID) }
    // Until the paired Macs are read, as when iOS made the window again, no row is chosen: the first page shown is
    // the one the person chose.
    let reading = hasKey && !directory.pairedRead
    let selected = reading ? nil : onStage ?? (choseUnlisted ? .add : Chosen.row(chosen, in: macs))
    var bar: HeaderState?
    var visitStage: MobileStageState?
    // A visit to a Mac no look lists, or one opened by the name typed or begun by a scan, shows where it was asked
    // for, also once a look lists its Mac while it pairs, unless the person stepped aside from it to that page.
    let asked = !steppedAside && (visit?.typed == true || visit?.scanned == true || unlisted)
    if selected == visitRow.map(SidebarItem.mac) || (selected == .add && asked), let page = visit?.page {
      (bar, visitStage) = Self.shown(page.0, page.1)
      bar?.controls?.between = picture.between
    }
    let unpaired = rows.filter { $0.mac.pairedKey == nil }
      .map(\.row)
    let seenAs = naming.map { typed in
      let name = MacName.chosen(typed, own: ownName) ?? ownName
      return SeenAsState(
        sentence: MobileWords.yourMacSees(name, here: facts.here),
        name: name.inSentence,
        change: MobileWords.change
      )
    }
    let adding = addPage(
      unpaired,
      routes: facts.routes,
      seenAs: seenAs,
      camera: selection.scan.camera,
      localNetwork: directory.localNetworkOff ? MobileWords.localNetworkOff : nil,
      typed: selection.typed,
      here: facts.here
    )
    let stage: MobileStageState
    if !hasKey {
      stage = .message(ViewerMessage(title: MobileWords.cantStart, body: MobileWords.keyUnreadable(facts.here)))
    } else if reading {
      stage = .ground
    } else if let visitStage {
      stage = visitStage
    } else if case .mac(let id) = selected, let listed = rows.first(where: { $0.mac.id == id }) {
      let (mac, row) = (listed.mac, listed.row)
      let field = naming.map {
        nameField(MobileWords.seesAs(row.name, here: facts.here), text: $0, placeholder: ownName)
      }
      let availability = MacAvailability.of(mac, opening: opening == mac.id, visiting: visiting == mac.id)
      var shown = MobileMacPageState(
        page: page(
          mac,
          row: row,
          facts: facts,
          opening: opening,
          visiting: visiting,
          editor: overlays.settings == nil ? editor : nil
        ),
        steps: availability == .notSharing ? HomeWords.turnOnSharing(row.name) : [],
        // It stays while the Mac is asked once more, so the page doesn't change under the finger for a moment.
        otherKey: mac.otherKey && visiting != mac.id ? otherKeyNote : nil,
        naming: field
      )
      if mac.isOutOfReach, !paired.contains(where: { $0.key == mac.pairedKey && !$0.routes.isEmpty }) {
        shown.away = AwayNoteState(
          title: MobileWords.awayFromHome,
          detail: MobileWords.needsTailscale,
          addByName: MobileWords.addByName
        )
      }
      // A paired Mac's facts are the page's, drawn in iOS's own group with Pointing.
      if let known = remembered[mac.id] {
        shown.facts = shown.page.facts.map { shared in
          MacFactsState(
            id: known.id,
            lastOpened: shared.lastOpened,
            opened: shared.opened,
            address: shared.address,
            reachedAt: shared.reachedAt,
            pointing: MobileSettingsPresenter.pointingMenu(picked: preferences.picks[known.id])
          )
        }
        shown.links = MacLinksState(
          rename: MobileWords.renameMac,
          forgetMac: MobileSettingsWords.forgetMac,
          forget: MacWords.forget,
          mac: known
        )
      }
      shown.page.facts = nil
      stage = .mac(shown)
    } else if selected == .add {
      stage = .add(adding)
    } else {
      stage = .ground
    }
    let savingCard = overlays.savingOpen && bar?.saving != nil ? visit?.chrome.savingCard : nil
    var shownPicture = visit.map { MobilePicturePresenter.state($0, facts: picture, preferences: preferences) }
    // The open card says that note's news, and more.
    if savingCard != nil, visit?.chrome.noteSaysHeat == true {
      shownPicture?.chrome.note = nil
    }
    return MobileMainState(
      home: HomePresenter.state(
        macs: rows,
        visit: visit,
        visitRow: visitRow,
        facts: facts,
        hasPaired: !paired.isEmpty,
        looking: directory.looking,
        read: hasKey && directory.pairedRead,
        menu: MacRowMenuState(
          rename: MobileWords.rename,
          details: HomeWords.details,
          forget: MacWords.forget,
          macs: remembered
        ),
        editor: editor,
        camera: selection.scan.camera
      ),
      selected: selected,
      stage: stage,
      bar: bar,
      picture: shownPicture,
      isOnStage: isOnStage,
      // With no key the home has nothing to list, so the page that says why is the one in front.
      front: hasKey ? selection.front : .page,
      columns: selection.columns.columns(onStage: MobileColumnsChoice.onStage(visit, steppedAside: steppedAside)),
      settings: overlays.settings,
      keys: stage == .picture ? overlays.keys : nil,
      strip: stage == .picture ? overlays.strip : nil,
      windowItems: visit == nil
        ? nil
        : WindowItems.beside(
          overlays.windowItems,
          keys: stage == .picture ? overlays.keys : nil,
          watching: shownPicture?.watching
        ),
      gestures: overlays.gestures,
      savingCard: savingCard,
      scan: selection.scan.isUp ? scanSheet(selection.scan, page: adding, visit: visit, here: facts.here) : nil,
      palette: overlays.palette
    )
  }

  /// What the scan sheet says of a read that wasn't a code to act on.
  ///
  /// - Parameter refused: The read, if the last one was such.
  /// - Returns: The words; nil for none, or for a code to act on.
  static func scanNote(_ refused: ScanRead?) -> String? {
    switch refused {
    case .notEcho: MobileWords.notEchoCode
    case .newer: MobileWords.newerCode
    case .open, .pair, nil: nil
    }
  }

  // The sheet for adding a Mac: the camera where it can scan, under it how to scan, or what was wrong with the last
  // read, then the other ways, as the page for adding a Mac has them; and, while it waits on the Mac just scanned, what
  // was scanned and where that Mac's visit stands: connecting until the Mac has the code's proof, then waiting for
  // Allow there.
  private static func scanSheet(
    _ scan: ScanFacts,
    page: AddMacPageState,
    visit: VisitShown?,
    here: Here
  ) -> ScanSheetState {
    let note = scanNote(scan.refused)
    let under = note.map(ScanUnder.note) ?? .aim(MobileWords.scanAim(here))
    let wait = scan.waitsFor.map { name in
      let asks = visit?.scanned == true && visit?.chrome.message?.isBusy == false
      return ScanWaitState(
        scanned: MobileWords.scannedMac(name),
        mac: (visit?.icon ?? .laptop).symbol,
        device: (here.inHand.ownIcon ?? .iPad).symbol,
        title: asks ? MobileWords.clickAllow(name) : MobileWords.connectingTo(name),
        detail: asks ? MobileWords.sheetAsks(here) : nil,
        waiting: ViewerWords.waitingTitle(name),
        cancel: MobileWords.cancel
      )
    }
    return ScanSheetState(
      title: MacWords.addMacTitle,
      cancel: MobileWords.cancel,
      camera: scan.showsCamera,
      under: under,
      typeName: scan.showsCamera ? MobileWords.typeName : nil,
      nameAsks: scan.nameAsks,
      page: page,
      opensLarge: scan.opensLarge,
      wait: wait
    )
  }

  // Under the title of the page for adding a Mac where the device can scan: what to do on the Mac and Scan Code; or,
  // while the camera can't scan, the other ways to add a Mac, naming only those the page shows, and in the button's
  // place why, with Open Settings where the person said no and can say yes there.
  private static func scanOffer(_ camera: CameraAccess?, here: Here, listed: Bool) -> AddMacScanState? {
    guard let camera else {
      return nil
    }
    let note = MobileWords.cameraNote(camera, here: here)
    return AddMacScanState(
      line: note == nil ? MobileWords.scanLine : listed ? MobileWords.pairWithoutCamera : MobileWords.typeWithoutCamera,
      scan: MobileWords.scanCode,
      note: note,
      openSettings: camera == .denied ? MobileWords.openSettings : nil
    )
  }

  // The paired Macs listed, as Forget asks about them, by their rows' ids.
  private static func remembered(
    _ macs: [ListedMac],
    paired: [PairedMac],
    looks: MacLooks,
    here: Here
  ) -> [String: RememberedMac] {
    var rows: [String: RememberedMac] = [:]
    for mac in macs {
      if let known = paired.first(where: { $0.key == mac.pairedKey }) {
        rows[mac.id] = MobileSettingsPresenter.remembered(known, looks: looks, here: here)
      }
    }
    return rows
  }

  // A Mac's page as iOS draws it: no badge on its corner and no pencil by its name, as the line under the name says its
  // state with its row's dot, and how a sharing Mac is reached; the editor of its name and icon opens from the foot of
  // the page, and Settings over the page shows its own. When it was last opened is among its facts, not a note under
  // Open. Its button for a Mac that is away or not sharing tries it again, or says Switch while another Mac is open
  // here, which it leaves, and its line or its steps say what may help; it is off only where no address is known.
  private static func page(
    _ mac: ListedMac,
    row: PanelMac,
    facts: PageFacts,
    opening: String?,
    visiting: String?,
    editor: MacEditorState?
  ) -> MacPageState {
    let route = row.dot == .live ? facts.routes[mac.id] : nil
    var page = MacPagePresenter.page(
      mac,
      row: row,
      facts: facts,
      opening: opening,
      visiting: visiting,
      edit: nil,
      editor: editor,
      saysOpened: false,
      status: .line(HomeWords.line(row.detail, then: route.map(HomeWords.reachedInWords)))
    )
    let tryAgain = visiting == nil ? HomeWords.tryAgain : row.open
    switch MacAvailability.of(mac, opening: opening == mac.id, visiting: visiting == mac.id) {
    case .offline:
      (page.line, page.note) = (MobileWords.offlineWakeIt, nil)
      if mac.address != nil {
        (page.open, page.canOpen) = (tryAgain, true)
      }
    case .outOfReach:
      (page.line, page.open, page.note) = (MobileWords.cantReachHere, tryAgain, nil)
    case .notSharing:
      (page.line, page.open, page.canOpen, page.note) = (HomeWords.sharingOff, tryAgain, true, nil)
    case .otherKey:
      page.line = MobileWords.mayNotBePaired
    case .opening, .visiting, .sharing, .unknown:
      break
    }
    return page
  }

  // What the page of a Mac that answered with another key says in its button's place.
  private static var otherKeyNote: OtherKeyNoteState {
    OtherKeyNoteState(
      title: MobileWords.otherKeyTitle,
      detail: MobileWords.otherKeyDetail,
      pairAgain: MobileWords.pairAgain
    )
  }

  // The field for this device's name, under what it is for.
  private static func nameField(_ label: String, text: String, placeholder: String) -> NameFieldState {
    NameFieldState(label: label, text: text, placeholder: placeholder)
  }

  // The visit's bar and stage as iOS draws them. The bar names the visit and is the one place that leaves it:
  // while connecting, the page's Cancel is the bar's button, and the page has none. Its controls are the Mac's.
  private static func shown(_ header: HeaderState, _ stage: StageState) -> (HeaderState, MobileStageState?) {
    var header = header
    guard case .connecting(var message) = stage, let cancel = message.secondary, cancel.event == .leave else {
      return (header, Self.stage(stage))
    }
    header.leave = cancel.title
    message.secondary = nil
    return (header, .connecting(message))
  }

  // The visit's stage as iOS draws it.
  private static func stage(_ stage: StageState) -> MobileStageState? {
    switch stage {
    case .connecting(let message):
      .connecting(message)
    case .message(let message):
      .message(message)
    case .picture:
      .picture
    case .mac, .pair:
      nil
    }
  }

  // The page for adding a Mac: what to do on the Mac and Scan Code where the device can scan; that Local Network is off
  // for Echo, when a look found it so; what the Mac will see this device as, until it first pairs; the Macs found that
  // this device isn't paired with, under where they were found, a title only while one is; the field for a Mac's
  // Tailscale name, with Pair once what is typed is a name or an address; and where to get Echo for the Mac.
  private static func addPage(
    _ found: [PanelMac],
    routes: [String: MacRoute],
    seenAs: SeenAsState?,
    camera: CameraAccess?,
    localNetwork: String?,
    typed: String,
    here: Here
  ) -> AddMacPageState {
    AddMacPageState(
      title: MacWords.addMacTitle,
      scan: scanOffer(camera, here: here, listed: !found.isEmpty),
      seenAs: seenAs,
      groups: foundGroups(found, routes: routes),
      pair: MobileWords.pair,
      localNetwork: localNetwork,
      openSettings: MobileWords.openSettings,
      tailscale: MobileWords.typeTailscaleName,
      typedPlaceholder: MobileWords.typedPlaceholder,
      typed: typed,
      canPairTyped: TypedAddress.address(typed) != nil,
      getEcho: MobileWords.getEcho,
      share: MobileWords.share,
      link: download
    )
  }

  // The Macs found, in a group for where they were found: those on the tailnet under "On Tailscale", the rest under
  // "On this network". A group with none isn't there.
  private static func foundGroups(_ found: [PanelMac], routes: [String: MacRoute]) -> [AddMacGroupState] {
    let onTailnet = found.filter { routes[$0.id] == .tailnet }
    let onNetwork = found.filter { routes[$0.id] != .tailnet }
    let groups = [
      AddMacGroupState(title: MacWords.onThisNetwork, macs: onNetwork),
      AddMacGroupState(title: MobileWords.onTailscale, macs: onTailnet),
    ]
    return groups.filter { !$0.macs.isEmpty }
  }
}
