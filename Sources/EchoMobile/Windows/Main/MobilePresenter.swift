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
  ///   - macs: The Macs listed, as found.
  ///   - paired: The paired Macs, with the routes kept for each.
  ///   - facts: What the Macs' pages say beyond their rows.
  ///   - looks: The names shown.
  ///   - editing: A Mac's name and icon while they are changed, from its row, its page or in Settings, if they are.
  ///   - chosen: The row the person chose, if any.
  ///   - looking: Whether a look is under way.
  ///   - localNetworkOff: Whether the last look found Local Network off for Echo.
  ///   - hasKey: Whether this device's key was read; without it nothing can be found or opened.
  ///   - pairedRead: Whether the paired Macs have been read since the window opened; until they have, nothing is
  ///     chosen and nothing stands on the page.
  ///   - visit: The visit as it shows, until it is left.
  ///   - aside: The serial of the visit the person last stepped aside from to another page, if any.
  ///   - shape: The size in pixels of the display the visit's picture shows, once known; at 100% the picture has its
  ///     whole room whatever it is, and scrolls in it.
  ///   - name: This device's name as typed, if it was; its field shows until this device first pairs.
  ///   - ownName: What the Macs call this device until the person names it, which its field shows while empty.
  ///   - typed: A Mac's Tailscale name or address as typed on the page for adding a Mac.
  ///   - scan: What the window shows of scanning a Mac's code.
  ///   - front: Which is in front while the window is one column wide, the list of Macs or the page.
  ///   - columns: What the system's sidebar button, or the system laying the two out, last made of the list and the
  ///     page while the window has room for both.
  ///   - settings: Settings, while open.
  ///   - lines: What the stage says over the visit's picture beyond what the visit draws.
  ///   - keys: The keys row, while it shows.
  ///   - strip: The strip of typed text over the row, while this device holds text.
  ///   - windowItems: What the bar's View menu holds after the controls, while there is a visit.
  ///   - lift: How far the picture's card rises at Fit, clear of a keyboard.
  ///   - footCover: How much of the picture's foot the keys row or a keyboard covers, which the notes stand above.
  ///   - last: What the person last used on the picture, which the note and the hint talk to.
  ///   - gestures: Help › Gestures, while open.
  ///   - savingOpen: Whether the person opened the card of the bar's saving mark; it shows while the bar has the mark.
  ///   - between: Whether the zoom is neither Fit nor 100%, so the bar's capsule shows neither chosen.
  ///   - trackpadRoom: Whether the picture's room is laid out as a trackpad, watching or controlling.
  ///   - settled: The visit's chrome as it last settled the picture's room (``SettledChrome``), which the watching bar
  ///     goes by through a reconnect.
  ///   - lesson: The trackpad lesson's step under way, while the person practises it on the trackpad.
  ///   - padPresses: How many taps clicked on the trackpad, each of which dips its pad.
  ///   - padLocked: Whether the drag lock holds the trackpad's button down, which the pad says in words.
  ///   - padPlaces: The pad's corner as the person has it.
  ///   - shownHeight: How tall the stage shows the picture while zoomed past Fit; nil at Fit.
  ///   - zoomedPad: How far past Fit the zoom is while the trackpad stays under the picture; nil otherwise.
  ///   - zoomMoves: Whether a zoom past Fit moves the picture now, by fingers or as it settles.
  ///   - rowCards: The keys row's cards as taking control would show them, where the watching bar stands meanwhile.
  ///   - picks: How fingers point on each paired Mac the person picked a way for, by the Mac's id in Settings.
  /// - Returns: What the window draws.
  static func state(
    macs: [ListedMac],
    paired: [PairedMac],
    facts: PageFacts,
    looks: MacLooks,
    editing: MacEdit?,
    chosen: Chosen?,
    looking: Bool,
    localNetworkOff: Bool,
    hasKey: Bool,
    pairedRead: Bool,
    visit: VisitShown?,
    aside: Int?,
    shape: CGSize?,
    name: String?,
    ownName: String,
    typed: String,
    scan: ScanFacts = ScanFacts(),
    front: MobileFront,
    columns: MobileColumnsChoice,
    settings: MobileSettingsState?,
    lines: StageLines,
    keys: KeyRowState?,
    strip: TypingStripState?,
    windowItems: WindowItemsState,
    lift: CGFloat,
    footCover: CGFloat,
    last: LastInput?,
    gestures: GestureListState?,
    savingOpen: Bool,
    between: Bool = false,
    trackpadRoom: Bool = false,
    settled: ViewerChromeState? = nil,
    lesson: PadGesture? = nil,
    padPresses: Int = 0,
    padLocked: Bool = false,
    padPlaces: PadPlacesState = PadPlacesState(),
    shownHeight: CGFloat? = nil,
    zoomedPad: ZoomedPad? = nil,
    zoomMoves: Bool = false,
    rowCards: KeyRowCards = KeyRowCapPresenter.cards(KeyRowChoice(), hardwareKeyboard: false),
    picks: [String: TouchMode] = [:]
  ) -> MobileMainState {
    let naming = paired.isEmpty ? name ?? "" : nil
    let editor = editing.flatMap { MacEditorPresenter.state($0, in: macs, here: facts.here) }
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
    let steppedAside = visit?.isSteppedAside(aside, chosen: chosen, visited: visited, in: macs) == true
    let isOnStage = visit?.onStage == true && !steppedAside
    let onStage = isOnStage ? visitRow.map(SidebarItem.mac) : nil
    let unlisted = visit != nil && visited == nil
    let choseUnlisted = unlisted && chosen == visit.map { .mac(choiceID: $0.choiceID) }
    // Until the paired Macs are read, as when iOS made the window again, no row is chosen: the first page shown is
    // the one the person chose.
    let reading = hasKey && !pairedRead
    let selected = reading ? nil : onStage ?? (choseUnlisted ? .add : Chosen.row(chosen, in: macs))
    var bar: HeaderState?
    var visitStage: MobileStageState?
    // A visit to a Mac no look lists, or one opened by the name typed or begun by a scan, shows where it was asked
    // for, also once a look lists its Mac while it pairs, unless the person stepped aside from it to that page.
    let asked = !steppedAside && (visit?.typed == true || visit?.scanned == true || unlisted)
    if selected == visitRow.map(SidebarItem.mac) || (selected == .add && asked), let page = visit?.page {
      (bar, visitStage) = Self.shown(page.0, page.1)
      bar?.controls?.between = between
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
      camera: scan.camera,
      localNetwork: localNetworkOff ? MobileWords.localNetworkOff : nil,
      typed: typed,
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
      var shown = MobileMacPageState(
        page: page(
          mac,
          row: row,
          facts: facts,
          opening: opening,
          visiting: visiting,
          editor: settings == nil ? editor : nil
        ),
        naming: field
      )
      if mac.isOutOfReach, !paired.contains(where: { $0.key == mac.pairedKey && !$0.routes.isEmpty }) {
        shown.page.note = nil
        shown.away = AwayNoteState(
          text: MobileWords.noRouteAway(row.name, scans: scan.camera != nil),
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
            pointing: MobileSettingsPresenter.pointingMenu(picked: picks[known.id])
          )
        }
        shown.links = MacLinksState(rename: MobileWords.rename, forget: MacWords.forget, mac: known)
      }
      shown.page.facts = nil
      stage = .mac(shown)
    } else if selected == .add {
      stage = .add(adding)
    } else {
      stage = .ground
    }
    return MobileMainState(
      home: HomePresenter.state(
        macs: rows,
        visit: visit,
        visitRow: visitRow,
        facts: facts,
        hasPaired: !paired.isEmpty,
        looking: looking,
        read: hasKey && pairedRead,
        menu: MacRowMenuState(
          rename: MobileWords.rename,
          details: HomeWords.details,
          forget: MacWords.forget,
          macs: remembered
        ),
        editor: editor,
        camera: scan.camera
      ),
      selected: selected,
      stage: stage,
      bar: bar,
      picture: visit.map { shown in
        picture(
          shown,
          shape: shown.chrome.scale == .fit ? shape : nil,
          lines: lines,
          lift: lift,
          cover: footCover,
          last: last,
          trackpadRoom: trackpadRoom,
          settled: settled,
          lesson: lesson,
          padPresses: padPresses,
          padLocked: padLocked,
          padPlaces: padPlaces,
          shownHeight: shown.chrome.scale == .fit ? nil : shownHeight,
          zoomedPad: shown.chrome.scale == .fit ? nil : zoomedPad,
          zoomMoves: zoomMoves,
          rowCards: rowCards
        )
      },
      isOnStage: isOnStage,
      // With no key the home has nothing to list, so the page that says why is the one in front.
      front: hasKey ? front : .page,
      columns: columns.columns(onStage: MobileColumnsChoice.onStage(visit, steppedAside: steppedAside)),
      settings: settings,
      keys: stage == .picture ? keys : nil,
      strip: stage == .picture ? strip : nil,
      windowItems: visit == nil ? nil : windowItems,
      gestures: gestures,
      savingCard: savingOpen && bar?.saving != nil ? visit?.chrome.savingCard : nil,
      scan: scan.isUp ? scanSheet(scan, page: adding, visit: visit, here: facts.here) : nil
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
        waiting: MobileWords.waitingFor(name),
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

  // A Mac's page as iOS draws it: no badge on its corner and no pencil by its name, as the line under the name says
  // its state with its row's dot, and how a sharing Mac is reached; the editor of its name and icon opens from the
  // foot of the page, and Settings over the page shows its own. When it was last opened is among its facts, not a
  // note under Open.
  private static func page(
    _ mac: ListedMac,
    row: PanelMac,
    facts: PageFacts,
    opening: String?,
    visiting: String?,
    editor: MacEditorState?
  ) -> MacPageState {
    let route = row.dot == .live ? facts.routes[mac.id] : nil
    return MacPagePresenter.page(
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

  // The visit's picture: the shape it stands in, what the Mac's window draws over its own, the control note while it
  // shows, or the gesture tip in its place, the line at its foot, and how far it rises clear of a keyboard. The note
  // names keys only once a hardware keyboard or pointer was used: till then, as when Take Control on the card began
  // control, it speaks to a finger.
  private static func picture(
    _ visit: VisitShown,
    shape: CGSize?,
    lines: StageLines,
    lift: CGFloat,
    cover: CGFloat,
    last: LastInput?,
    trackpadRoom: Bool,
    settled: ViewerChromeState?,
    lesson: PadGesture?,
    padPresses: Int,
    padLocked: Bool,
    padPlaces: PadPlacesState,
    shownHeight: CGFloat?,
    zoomedPad: ZoomedPad?,
    zoomMoves: Bool,
    rowCards: KeyRowCards
  ) -> MobilePictureState {
    var chrome = visit.chrome
    let practising = trackpadRoom && lesson != nil
    if lines.gestureTip {
      chrome.controlNote = ControlNote(lead: MobileWords.gestureTip, keys: nil, tail: nil)
    } else if practising {
      chrome.controlNote = ControlNote(lead: MobileWords.lessonNote(chrome.name), keys: nil, tail: nil)
    } else if last != .keyOrClick {
      chrome.controlNote = ControlNote(lead: MobileWords.tapsGo(chrome.name), keys: nil, tail: nil)
    }
    let watching = watchingBar(visit, settled: settled, last: last, cards: rowCards)
    var picture = MobilePictureState(
      shape: shape,
      chrome: chrome,
      showsControlNote: lines.noteShown || lines.gestureTip,
      hint: hint(visit, lines: lines, card: watching != nil),
      lift: lift,
      footCover: cover
    )
    picture.trackpadRoom = trackpadRoom
    picture.lesson = practising ? lesson.map { TrackpadLessonPresenter.state($0, mac: chrome.name) } : nil
    picture.padPresses = padPresses
    picture.padPlaces = padPlaces
    picture.padNote = padLocked ? MobileWords.dragLocked : nil
    picture.shownHeight = shownHeight
    picture.zoomedPad = zoomedPad
    picture.zoomMoves = zoomMoves
    picture.watching = watching
    return picture
  }

  // The bar in the keys row's place while the person watches a Mac that lets this device control it, once its picture
  // shows: that touches stay here, and Take Control at the thumb, with the control shortcut beside it once a hardware
  // keyboard or pointer was used, standing where the row's cards will.
  private static func watchingBar(
    _ visit: VisitShown,
    settled: ViewerChromeState?,
    last: LastInput?,
    cards: KeyRowCards
  ) -> WatchingBarState? {
    guard let chrome = SettledChrome.room(visit.chrome, settled: settled), visit.onStage, chrome.hasPicture,
      chrome.canControl, chrome.chosen == .watching
    else {
      return nil
    }
    return WatchingBarState(
      note: MobileWords.touchesStay,
      take: MobileWords.takeControl,
      keys: last == .keyOrClick ? chrome.controlNote.keys : nil,
      cards: cards
    )
  }

  // The line at the picture's foot while it has the stage: the keys that send the Mac what went to this device in its
  // place while that line plays, and otherwise, while watching, the Mac's control hint. The watching bar says it in
  // the hint's place while it shows, and once control began no line says how to take it.
  private static func hint(_ visit: VisitShown, lines: StageLines, card: Bool) -> ControlHintState? {
    guard visit.onStage, var hint = visit.controlHint(plays: lines.plays) else {
      return nil
    }
    if let line = lines.switchLine {
      hint.keys = line.keys
      hint.words = line.words(on: visit.chrome.name)
    } else if card || visit.chrome.chosen != .watching {
      return nil
    }
    return hint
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
    case .mac, .empty:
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
      AddMacGroupState(title: MobileWords.nearby, macs: onNetwork),
      AddMacGroupState(title: MobileWords.onTailscale, macs: onTailnet),
    ]
    return groups.filter { !$0.macs.isEmpty }
  }
}
