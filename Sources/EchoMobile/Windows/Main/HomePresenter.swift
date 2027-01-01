import EchoFront
import EchoLink
import EchoUI

/// The home on iOS, from the Macs listed, the visit and what a look found. The Mac a visit is open to, once it let this
/// device in, has the card at the top, also when no look lists it; with none open the card is the paired Mac opened
/// last here. The other paired Macs follow, the one opened last first, those never opened after in the order they are
/// listed, so the order changes only as a Mac is opened, never as one's state does; Macs found nearby and never paired
/// go under Nearby. A Mac says where it stands in plain words: Ready, Sharing is off, Can't reach, Offline, Not the
/// device you paired, and after a tap it didn't answer, Didn't answer; then, for a Mac ready or away, when it was last
/// opened here. Away Macs are drawn faded, and while Local Network is off for Echo the home says so under the card, for
/// an away Mac that Tailscale leads no way to now, in the place of what to check on a Mac it hid. Until the paired Macs
/// are read the home says nothing: neither that it is looking nor that there are no Macs. With no paired Mac it says
/// what to do on the Mac, over the Macs found nearby, or while a look finds none yet over that it is looking, and the
/// button at its foot says Scan Code where the device can scan. A Mac found nearby is then the one thing to do, its
/// Pair in blue, and that button goes quiet.
enum HomePresenter {
  /// The home.
  ///
  /// - Parameters:
  ///   - macs: The Macs listed, as found, each with its row (``MacRowPresenter/rows(_:looks:opening:visiting:)``).
  ///   - visit: The visit as it shows, until it is left.
  ///   - visitRow: The visited Mac's row, as the draw found it among `macs` (``VisitShown/row(in:)``); nil with no
  ///     visit.
  ///   - directory: The paired Macs and whether they are read, where each Mac was found and when it was last opened,
  ///     and how the look goes.
  ///   - menu: The menu of each paired Mac's row.
  ///   - controls: Whether a Mac opened is controlled from its first picture, which the card's button then says.
  ///   - eitherWay: The Macs that can be opened to watch and to control, by their rows' ids, whose card offers both.
  ///   - editor: The editor of a Mac's name and icon, while one is changed.
  ///   - camera: Whether Echo may use the camera, as the system last said; nil where the device can't scan. The home
  ///     with no Mac offers Scan Code first while it can.
  /// - Returns: What the home draws.
  static func state(
    macs: [ListedRow],
    visit: VisitShown?,
    visitRow: String?,
    directory: DirectoryFacts,
    menu: MacRowMenuState,
    controls: Bool = false,
    eitherWay: Set<String> = [],
    editor: MacEditorState?,
    camera: CameraAccess?
  ) -> HomeState {
    let facts = directory.pages
    let read = directory.hasKey && directory.pairedRead
    let open = visit.flatMap { $0.letIn && !$0.ended ? $0 : nil }
    let card = open.flatMap { visit in
      visitRow.map { openNow(visit, id: $0, route: facts.routes[$0]) }
    }
    let shown = macs.filter { card == nil || $0.mac.id != visitRow }
      .map { listed in
        Shown(mac: listed.mac, row: listed.row, visit: listed.mac.id == visitRow ? visit : nil)
      }
    let paired = latestFirst(shown.filter { $0.mac.pairedKey != nil }, facts: facts)
    let last = card == nil ? paired.first : nil
    let others = last == nil ? paired : Array(paired.dropFirst())
    let nearby = shown.filter { $0.mac.pairedKey == nil }
    let row = { (shown: Shown) in
      mac(shown, directory: directory, visiting: card != nil)
    }
    let none = read && card == nil && paired.isEmpty
    // One nobody answered at just now is no longer the thing to do.
    let found = none && nearby.contains { !$0.mac.isOutOfReach }
    let note = MobilePresenter.localNetworkNote(directory)
    // One a way over Tailscale leads to isn't away for want of this network.
    let isAway = { (mac: Shown) in
      HomeStanding.of(mac.mac, row: mac.row, visit: mac.visit).away && directory.needsLocalNetwork(mac.mac.choiceID)
    }
    // What to do on the Mac shows from the start of a look, so it stands in one place as the look finds Macs or none.
    let empty = none ? empty(here: facts.here, localNetwork: note, camera: camera, found: found) : nil
    var home = HomeState(
      title: HomeWords.title,
      add: read ? add(camera: camera, labelled: empty != nil, isPrimary: !found) : nil,
      addLabelled: empty != nil,
      settings: MobileWords.settings,
      openNow: card,
      last: last.map { lastMac($0, directory: directory, controls: controls, eitherWay: eitherWay) },
      localNetwork: paired.contains(where: isAway) ? note : nil,
      heading: (card != nil || last != nil) && !others.isEmpty ? HomeWords.otherMacs : nil,
      macs: others.map(row),
      nearbyHeading: nearby.isEmpty ? nil : HomeWords.nearby,
      nearby: nearby.map { primary(row($0), found && !$0.mac.isOutOfReach) },
      looking: none && directory.looking && nearby.isEmpty ? MacWords.lookingForMacs : nil,
      empty: empty,
      menu: menu,
      editor: editor
    )
    // Only turning it on brings the card's Mac back, so that is the thing to do.
    if home.localNetwork != nil, last.map(isAway) == true {
      home.localNetwork?.isPrimary = true
      home.last?.isPrimary = false
    }
    return home
  }

  // A Mac the home shows, with its row as the Mac's window has it and the visit to it, if one is under way or ended.
  private struct Shown {
    let mac: ListedMac
    let row: PanelMac
    let visit: VisitShown?
  }

  // The Macs, the one opened last here first; those never opened after them, in the order they came.
  private static func latestFirst(_ shown: [Shown], facts: PageFacts) -> [Shown] {
    shown.enumerated()
      .sorted { one, other in
        switch (facts.opened(one.element.mac), facts.opened(other.element.mac)) {
        case (.some(let first), .some(let second)) where first != second: first > second
        case (.some, nil): true
        case (nil, .some): false
        default: one.offset < other.offset
        }
      }
      .map(\.element)
  }

  // The button at the list's foot, which opens the sheet for adding a Mac: scanning a Mac's code where the device can
  // scan, and where it can't saying why over the other ways. With its words, on the home with no Mac, it says which of
  // the two it is; its symbol, scanning's, shows with them only where it scans.
  private static func add(camera: CameraAccess?, labelled: Bool, isPrimary: Bool) -> HomeAction {
    let scans = camera?.canScan == true
    guard labelled else {
      return HomeAction(title: MacWords.addMacTitle, symbol: "qrcode.viewfinder", event: .scan(.open))
    }
    return HomeAction(
      title: scans ? MobileWords.scanCode : MacWords.addMacTitle,
      symbol: scans ? "qrcode.viewfinder" : nil,
      event: .scan(.open),
      isPrimary: isPrimary
    )
  }

  // A Mac found nearby, pairing it being what there is to do on the home while this device knows no Mac.
  private static func primary(_ mac: HomeMacState, _ isPrimary: Bool) -> HomeMacState {
    var mac = mac
    mac.isPrimary = isPrimary
    return mac
  }

  // What the home says with no Mac: what to do on the Mac in three steps, then the other ways to add a Mac, in its
  // sheet, the button at the foot being Scan Code; or, where the device can't scan, that button being Add a Device, why
  // the camera can't where it has one, with Open Settings where the person said no and can say yes there.
  private static func empty(
    here: Here,
    localNetwork: LocalNetworkNoteState?,
    camera: CameraAccess?,
    found: Bool
  ) -> HomeEmptyState {
    let canScan = camera?.canScan == true
    return HomeEmptyState(
      title: MacWords.addFirstMac,
      detail: HomeWords.firstMacDetail(here),
      stepsHeading: found ? HomeWords.notHere : nil,
      link: MobilePresenter.download,
      share: MobileWords.share,
      steps: [
        HomeWords.getEcho(MobilePresenter.download?.host() ?? ""),
        HomeWords.turnOnSharing,
        HomeWords.pair(scans: canScan),
      ],
      other: canScan ? HomeAction(title: HomeWords.otherWays, symbol: nil, event: .scan(.otherWays)) : nil,
      localNetwork: localNetwork,
      note: camera.flatMap { MobileWords.cameraNote($0, here: here) },
      openSettings: camera == .denied ? MobileWords.openSettings : nil,
      waits: HomeWords.macsShowHere
    )
  }

  // The card of the Mac open here: where the visit stands, then how the Mac is reached while its picture is live,
  // and a still of the picture while the visit has one in its place.
  private static func openNow(_ visit: VisitShown, id: String, route: MacRoute?) -> OpenNowState {
    let chrome = visit.chrome
    let route = chrome.message == nil && !chrome.dimmed ? route : nil
    return OpenNowState(
      heading: HomeWords.openNow,
      id: id,
      name: chrome.name,
      symbol: visit.icon.symbol,
      status: chrome.status,
      line: HomeWords.line(chrome.status, then: route.map(HomeWords.reached)),
      dot: chrome.dot,
      expands: true,
      leave: ViewerWords.disconnect,
      leaveSpoken: HomeWords.disconnect(chrome.name.inSentence),
      showsPicture: HomeLive.picture(chrome) != nil,
      isDimmed: chrome.dimmed,
      spoken: HomeWords.spoken(chrome.name, chrome.status, then: route.map(HomeWords.reachedInWords)),
      hint: HomeWords.shows(chrome.name.inSentence)
    )
  }

  /// A button that opens a Mac to watch it or to control it, whichever it opens in by itself.
  ///
  /// - Parameters:
  ///   - id: Its row's id.
  ///   - name: Its name.
  ///   - controls: Whether the button controls it.
  /// - Returns: The button.
  static func opens(_ id: String, named name: String, controls: Bool) -> OtherOpenState {
    let opens = HomeWords.opens(name, controls: controls)
    return OtherOpenState(
      title: opens.words,
      spoken: opens.spoken,
      symbol: opens.symbol,
      event: controls ? .openControlling(id) : .openWatching(id)
    )
  }

  // The card of the Mac opened last: Watch, or Control where every Mac opens controlled, with the other of the two
  // beside it; or, where it didn't answer or isn't sharing, what to do and Try Again. Of one Local Network hid there is
  // nothing to check on it.
  private static func lastMac(
    _ shown: Shown,
    directory: DirectoryFacts,
    controls: Bool,
    eitherWay: Set<String>
  ) -> LastMacState {
    let facts = directory.pages
    let (id, name) = (shown.mac.id, shown.row.name)
    let standing = HomeStanding.of(shown.mac, row: shown.row, visit: shown.visit)
    let tap = HomeTap.of(
      shown.mac,
      opening: shown.row.reach == .opening,
      visiting: false,
      hasPaired: !directory.paired.isEmpty
    )
    let isHidden = shown.visit.map(directory.localNetworkHid) ?? false
    let trouble = isHidden ? nil : trouble(standing, name: name.inSentence)
    let opens = trouble == nil && !isHidden
    let way = opens ? self.opens(id, named: name, controls: controls) : nil
    return LastMacState(
      heading: facts.opened(shown.mac) == nil ? nil : HomeWords.lastOpened,
      id: id,
      summary: summary(shown, standing: standing, facts: facts),
      button: way?.title ?? HomeWords.tryAgain,
      buttonSpoken: way?.spoken ?? HomeWords.tryAgain,
      buttonSymbol: way?.symbol ?? "arrow.clockwise",
      event: way?.event ?? .main(.open(id: id)),
      isOpening: trouble == nil && tap == .busy,
      other: opens && eitherWay.contains(id) ? self.opens(id, named: name, controls: !controls) : nil,
      trouble: trouble,
      more: HomeWords.more
    )
  }

  // What the card says to check: on a Mac that didn't answer, that it is awake, sharing, and on Tailscale when away;
  // on one not sharing, to turn sharing on.
  private static func trouble(_ standing: HomeStanding, name: String) -> HomeTroubleState? {
    switch standing.kind {
    case .unanswered:
      .check(
        heading: HomeWords.checkThese(name),
        [
          HomeCheckState(symbol: "bolt", text: HomeWords.checkAwake),
          HomeCheckState(symbol: "macbook.and.iphone", text: HomeWords.checkSharing),
          HomeCheckState(symbol: "point.3.connected.trianglepath.dotted", text: HomeWords.checkTailscale),
        ]
      )
    case .notSharing:
      .tell(HomeWords.turnSharingOn(name))
    default:
      nil
    }
  }

  // A Mac's row: where it stands, or that it is pairing, or the visit's own state while a visit to it is being opened
  // or has ended.
  private static func mac(_ shown: Shown, directory: DirectoryFacts, visiting: Bool) -> HomeMacState {
    let name = shown.row.name
    let tap = HomeTap.of(
      shown.mac,
      opening: shown.row.reach == .opening,
      visiting: visiting,
      hasPaired: !directory.paired.isEmpty
    )
    let standing = HomeStanding.of(shown.mac, row: shown.row, visit: shown.visit)
    return HomeMacState(
      id: shown.mac.id,
      choiceID: shown.mac.choiceID,
      summary: summary(shown, standing: standing, facts: directory.pages),
      // One away may not answer, so its row doesn't hold out a switch.
      action: tap == .switchTo && standing.away ? .open : tap.action,
      hint: HomeWords.hint(tap, name: name.inSentence),
      info: HomeWords.detailsOf(name)
    )
  }

  // What the home says of a Mac on its row and on the card alike: its icon and name, where it stands, then, for a Mac
  // ready or away, when it was last opened here.
  private static func summary(_ shown: Shown, standing: HomeStanding, facts: PageFacts) -> HomeMacSummary {
    let name = shown.row.name
    let more = more(shown.mac, standing: standing, facts: facts)
    return HomeMacSummary(
      name: name,
      symbol: shown.row.symbol,
      status: standing.state,
      line: HomeWords.line(standing.state, then: more),
      dot: standing.dot,
      isDimmed: standing.away,
      spoken: HomeWords.spoken(name, standing.state, then: more)
    )
  }

  // When a Mac ready or away was last opened here, after its state, if it was.
  private static func more(_ mac: ListedMac, standing: HomeStanding, facts: PageFacts) -> String? {
    guard standing.saysWhenOpened, let opened = facts.opened(mac) else {
      return nil
    }
    return LastOpenedWords.short(opened, now: facts.now, calendar: facts.calendar)
  }
}
