import EchoFront
import EchoLink
import EchoUI

/// The introduction's last page on the Mac: a code for an iPhone or iPad, and the person's other Macs.
extension MacIntroductionPresenter {
  /// The page.
  ///
  /// - Parameters:
  ///   - facts: What the introduction alone draws from.
  ///   - window: What the main window draws from.
  /// - Returns: What it draws.
  static func add(_ facts: MacIntroductionFacts, in window: MainFacts) -> MacIntroductionState {
    // Whoever may only open this Mac isn't on the page of one that only sees others, so nothing there is paired yet.
    let isPaired = facts.directory.paired.contains { facts.shares || $0.address != nil }
    let problem = SettingsPresenter.shareProblem(facts.problem, reopening: window.reopening)
    let note = facts.shares ? MacIntroductionWords.getEchoOrBeta : IntroductionWords.getEcho
    return MacIntroductionState(
      frame: IntroductionPresenter.page(
        .add,
        title: facts.shares ? MacIntroductionWords.addDevices : MacIntroductionWords.addMacs,
        line: isPaired ? MacIntroductionWords.addAnother : MacIntroductionWords.pairOnce,
        note: problem == nil ? note : nil,
        main: IntroductionPresenter.onward(
          isPaired ? IntroductionWords.done : IntroductionWords.notNow,
          ready: isPaired
        )
      ),
      body: .devices(devices(facts, in: window)),
      problem: problem
    )
  }

  private static func devices(_ facts: MacIntroductionFacts, in window: MainFacts) -> MacDevicesState {
    let macs = macs(facts, in: window)
    let looks = looks(facts)
    let tailscale = tailscale(facts)
    return MacDevicesState(
      phone: facts.shares ? phone(window) : nil,
      joined: facts.shares ? joined(facts, looks: window.looks) : nil,
      heading: MainWords.nearbyMacs,
      macs: macs,
      pair: IntroductionWords.pair,
      paired: MacIntroductionWords.paired,
      notHere: macs.isEmpty ? nil : looks.under,
      look: macs.isEmpty || !looks.goOn ? nil : MainPresenter.lookAgain(window),
      empty: macs.isEmpty ? looks.empty : nil,
      isLooking: macs.isEmpty && looks.goOn,
      elsewhere: tailscale == nil ? nil : MacIntroductionWords.elsewhere,
      tailscale: tailscale
    )
  }

  // No code can be shown while sharing isn't running, nor while an update hands it over.
  private static func phone(_ window: MainFacts) -> PairCodeRowState {
    PairCodeRowState(
      symbol: "iphone",
      title: MacIntroductionWords.phone,
      detail: MacIntroductionWords.phoneDetail,
      show: PairCodeWords.showCode,
      isEnabled: window.panel.isSharing && window.panel.canShare
    )
  }

  private static func joined(_ facts: MacIntroductionFacts, looks: MacLooks) -> String? {
    guard let phone = facts.directory.paired.last(where: { $0.address == nil && !isMac($0) }) else {
      return nil
    }
    let look = looks.look(of: phone)
    return look.shownName(own: phone.name)
  }

  // Those to pair with, those that may open this Mac and weren't found, then those paired, each once. Who may open this
  // Mac is said only while the person shares it.
  private static func macs(_ facts: MacIntroductionFacts, in window: MainFacts) -> [MacDeviceState] {
    let paired = facts.directory.paired
    let found = window.macs.filter { $0.pairedKey == nil }
    let key = { (mac: ListedMac) in mac.address.flatMap { facts.directory.key(at: $0) } }
    let foundKeys = Set(found.compactMap(key))
    let letIn = facts.shares ? paired.filter { $0.mayConnectHere && $0.address == nil } : []
    let opening = window.visit?.row(in: window.macs) ?? window.opening
    let toPair = found.map { mac in
      toPair(mac, isLetIn: letIn.contains { $0.key == key(mac) }, opening: opening, in: window)
    }
    let away = letIn.filter { isMac($0) && !foundKeys.contains($0.key) }
    let opened = paired.filter { $0.address != nil }
    return toPair
      + away.map { known($0, as: MacIntroductionWords.canOpenThisMac, end: .none, looks: window.looks) }
      + opened.map { known($0, as: MacIntroductionWords.paired, end: .paired, looks: window.looks) }
  }

  // A Mac to pair with, as the pair page has it. Until the visit Pair started has a message of its own, its row says
  // it connects and no other can be pressed; nor can any while Echo is closed for an update, when Pair does nothing.
  private static func toPair(
    _ mac: ListedMac,
    isLetIn: Bool,
    opening: String?,
    in window: MainFacts
  ) -> MacDeviceState {
    let row = MacRowPresenter.row(mac, look: window.looks.look(of: mac), opening: opening, visiting: nil)
    var shown = MainPresenter.nearby(row)
    if isLetIn, !row.isOpening {
      shown.detail = MacIntroductionWords.canOpenThisMac
    }
    shown.canPair = shown.canPair && opening == nil && !window.reopening
    return MacDeviceState(mac: shown, end: .pair)
  }

  // A Mac known by its key, wherever it is.
  private static func known(
    _ mac: PairedMac,
    as detail: String,
    end: MacDeviceState.End,
    looks: MacLooks
  ) -> MacDeviceState {
    let look = looks.look(of: mac)
    let shown = NearbyMacState(
      id: mac.rowID,
      name: look.shownName(own: mac.name),
      detail: detail,
      symbol: look.shownIcon(own: mac.name, device: mac.device).symbol,
      dot: nil,
      isDimmed: false,
      canPair: false
    )
    return MacDeviceState(mac: shown, end: end)
  }

  private static func isMac(_ mac: PairedMac) -> Bool {
    MacIcon.macs.contains(.shown(mac.device, named: mac.name))
  }

  // What the list says of the looks: the line under its rows, the lines in their place while there are none, and
  // whether the looks go on. With Local Network off they do only where Tailscale is asked too.
  private static func looks(_ facts: MacIntroductionFacts) -> (under: String, empty: IntroductionLine, goOn: Bool) {
    let words = MacIntroductionWords.self
    guard facts.lastLook == .refused else {
      return (words.notHere, IntroductionLine(title: words.looking, detail: words.lookingDetail), true)
    }
    guard facts.hasTailscale else {
      let empty = IntroductionLine(title: IntroductionWords.cantLook, detail: words.cantLookDetail)
      return (words.cantLookInALine, empty, false)
    }
    let empty = IntroductionLine(title: words.cantLookHere, detail: words.cantLookHereDetail)
    return (words.cantLookHereInALine, empty, true)
  }

  // Only while there is something to do about it: to get it, or, once a look found no Mac there, to open it, where the
  // person signs in.
  private static func tailscale(_ facts: MacIntroductionFacts) -> RowAction? {
    guard facts.hasTailscale else {
      return RowAction(title: MacIntroductionWords.getTailscale, event: .getTailscale)
    }
    guard facts.lastLook != nil, facts.directory.onTailnet.isEmpty else {
      return nil
    }
    return RowAction(title: MacIntroductionWords.openTailscale, event: .openTailscale)
  }
}
