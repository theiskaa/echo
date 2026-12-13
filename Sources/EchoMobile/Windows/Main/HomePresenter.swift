import EchoFront
import EchoLink
import EchoUI

/// The home on iOS, from the Macs listed, the visit and what a look found. The Mac a visit is open to, once it let
/// this device in, stands in Open now and not in the list, also when no look lists it; the others keep the order they
/// are listed in, under "All" only then. A Mac being opened stays in the list and says where its visit stands, and one
/// whose visit ended says how until the ending is closed. A sharing Mac's line says how it is reached, and one that
/// didn't answer or is offline, drawn faded, when it was last opened here. Until the paired Macs are read the home
/// says nothing: neither that it is looking nor that there are no Macs. With none, it says what to do on the Mac and
/// offers Scan Code first where the device can scan, or says why the camera can't.
enum HomePresenter {
  /// The home.
  ///
  /// - Parameters:
  ///   - macs: The Macs listed, as found.
  ///   - rows: Their rows, in the same order, from ``MacRowPresenter/row(_:look:opening:visiting:)``.
  ///   - visit: The visit as it shows, until it is left.
  ///   - facts: Where each Mac was found and when it was last opened.
  ///   - hasPaired: Whether this device has paired with a Mac.
  ///   - looking: Whether a look is under way.
  ///   - read: Whether the Macs this device knows have been read.
  ///   - menu: The menu of each paired Mac's row.
  ///   - editor: The editor of a Mac's name and icon, while one is changed.
  ///   - camera: Whether Echo may use the camera, as the system last said; nil where the device can't scan. The home
  ///     with no Mac offers Scan Code first while it can.
  /// - Returns: What the home draws.
  static func state(
    macs: [ListedMac],
    rows: [PanelMac],
    visit: VisitShown?,
    facts: PageFacts,
    hasPaired: Bool,
    looking: Bool,
    read: Bool,
    menu: MacRowMenuState,
    editor: MacEditorState?,
    camera: CameraAccess?
  ) -> HomeState {
    let visited = visit?.row(in: macs)
    let open = visit.flatMap { $0.letIn && !$0.ended ? $0 : nil }
    let card = open.map { visit in
      let id = visit.row(in: macs)
      return openNow(visit, id: id, route: facts.routes[id])
    }
    let listed = zip(macs, rows)
      .filter { mac, _ in card == nil || mac.id != visited }
      .map { mac, row in
        self.mac(
          mac,
          row: row,
          visit: mac.id == visited ? visit : nil,
          facts: facts,
          visiting: card != nil,
          hasPaired: hasPaired
        )
      }
    let none = read && card == nil && listed.isEmpty
    let empty = none && !looking ? empty(here: facts.here, camera: camera) : nil
    return HomeState(
      title: HomeWords.title,
      add: read ? add(camera: camera, labelled: empty != nil) : nil,
      addLabelled: empty != nil,
      settings: MobileWords.settings,
      openNow: card,
      heading: card != nil && !listed.isEmpty ? HomeWords.all : nil,
      macs: listed,
      looking: none && looking ? MacWords.lookingForMacs : nil,
      empty: empty,
      hint: hasPaired ? HomeWords.hint : nil,
      menu: menu,
      editor: editor
    )
  }

  // The button at the list's foot: it scans a Mac's code where the device can scan; where it can't, it opens the page
  // for adding a Mac, which says why the camera can't and offers the other ways. With its words, on the home with no
  // Mac, it says which of the two it does; its symbol, scanning's, shows only where it scans.
  private static func add(camera: CameraAccess?, labelled: Bool) -> HomeAction {
    let scans = scans(camera)
    let event: MobileEvent = scans ? .scan(.open) : .main(.select(.add))
    guard labelled else {
      return HomeAction(title: MacWords.addMacTitle, symbol: "qrcode.viewfinder", event: event)
    }
    return HomeAction(
      title: scans ? MobileWords.scanCode : MacWords.addMacTitle,
      symbol: scans ? "qrcode.viewfinder" : nil,
      event: event
    )
  }

  // Whether the device can scan a Mac's code: it has a camera Echo may use, or may ask for.
  private static func scans(_ camera: CameraAccess?) -> Bool {
    camera == .notAsked || camera == .allowed
  }

  // What the home says with no Mac: what to do on the Mac in two steps, then the way to the page for adding a Mac,
  // the floating button being Scan Code; or, where the device can't scan, that button being Add a Mac, why the camera
  // can't where it has one, with Open Settings where the person said no and can say yes there.
  private static func empty(here: Here, camera: CameraAccess?) -> HomeEmptyState {
    let canScan = scans(camera)
    return HomeEmptyState(
      title: HomeWords.firstMac,
      detail: HomeWords.firstMacDetail(here),
      steps: [HomeWords.turnOnSharing, HomeWords.pair(scans: canScan)],
      other: canScan ? HomeAction(title: HomeWords.otherWays, symbol: nil, event: .main(.select(.add))) : nil,
      note: camera.flatMap { MobileWords.cameraNote($0, here: here) },
      openSettings: camera == .denied ? MobileWords.openSettings : nil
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
      show: MacWords.show,
      showsPicture: HomeLive.picture(chrome) != nil,
      isDimmed: chrome.dimmed,
      spoken: HomeWords.spoken(chrome.name, chrome.status, then: route.map(HomeWords.reachedInWords)),
      hint: HomeWords.shows(chrome.name.inSentence)
    )
  }

  // A Mac's row: the visit's own state while a visit to it is being opened or has ended, else the Mac's.
  private static func mac(
    _ mac: ListedMac,
    row: PanelMac,
    visit: VisitShown?,
    facts: PageFacts,
    visiting: Bool,
    hasPaired: Bool
  ) -> HomeMacState {
    let tap = HomeTap.of(
      mac,
      opening: row.reach == .opening,
      ended: visit?.ended == true,
      visiting: visiting,
      hasPaired: hasPaired
    )
    let away = visit == nil && !mac.otherKey && (mac.online == false || mac.isOutOfReach)
    let state = visit?.chrome.status ?? row.detail
    let more = visit == nil ? self.more(mac, row: row, away: away, facts: facts) : nil
    return HomeMacState(
      id: mac.id,
      name: row.name,
      symbol: row.symbol,
      status: state,
      line: HomeWords.line(state, then: more?.shown),
      dot: visit == nil ? row.dot : nil,
      isDimmed: away,
      action: tap.action,
      spoken: HomeWords.spoken(row.name, state, then: more?.spoken),
      hint: HomeWords.hint(tap, name: row.name.inSentence)
    )
  }

  // What follows a Mac's state in its line, as shown and as spoken: how a sharing Mac is reached, where a look found
  // a route, or when a Mac away was last opened here, if it was.
  private static func more(
    _ mac: ListedMac,
    row: PanelMac,
    away: Bool,
    facts: PageFacts
  ) -> (shown: String, spoken: String)? {
    if row.dot == .live, let route = facts.routes[mac.id] {
      return (HomeWords.reached(route), HomeWords.reachedInWords(route))
    }
    if away, let opened = facts.lastOpened[mac.choiceID] ?? facts.lastOpened[mac.id] {
      let words = LastOpenedWords.short(opened, now: facts.now, calendar: facts.calendar)
      return (words, words)
    }
    return nil
  }
}
