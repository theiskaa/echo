import EchoFront
import EchoLink
import EchoUI

/// The introduction's last page on the Mac: the person's other devices, and a code for an iPhone or iPad.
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
    let isReady = isPaired && !isHeld(facts)
    return MacIntroductionState(
      frame: IntroductionPresenter.page(
        .add,
        title: MacIntroductionWords.addDevices,
        line: isReady ? MacIntroductionWords.addAnother : MacIntroductionWords.pairOne,
        main: IntroductionPresenter.onward(IntroductionWords.done, ready: isReady)
      ),
      body: .devices(devices(facts, in: window, pairsNext: !isPaired && !isHeld(facts))),
      problem: SettingsPresenter.shareProblem(facts.problem, reopening: window.reopening)
    )
  }

  // Until something is paired the first Pair that can be pressed is the thing to do, not Done.
  private static func devices(
    _ facts: MacIntroductionFacts,
    in window: MainFacts,
    pairsNext: Bool
  ) -> MacDevicesState {
    var macs = macs(facts, in: window)
    if pairsNext, let first = macs.firstIndex(where: \.mac.canPair) {
      macs[first].isMain = true
    }
    return MacDevicesState(
      heading: MacIntroductionWords.heading,
      macs: macs,
      pair: IntroductionWords.pair,
      paired: MacIntroductionWords.paired,
      look: look(facts, isEmpty: macs.isEmpty, in: window),
      notice: notice(facts, isEmpty: macs.isEmpty),
      phone: facts.shares ? phone(facts, in: window) : nil,
      otherWays: MacIntroductionWords.otherWays,
      elsewhere: tailscale(facts)
        .map { action in
          MacDevicesState.Elsewhere(
            line: IntroductionLine(
              title: MacIntroductionWords.elsewhere,
              detail: MacIntroductionWords.elsewhereDetail
            ),
            action: action
          )
        },
      getEcho: facts.shares ? MacIntroductionWords.getEchoOrBeta : IntroductionWords.getEcho
    )
  }

  // No code can be shown while sharing couldn't start, nor while an update hands it over. Sharing that waits starts as
  // one is asked for.
  private static func phone(_ facts: MacIntroductionFacts, in window: MainFacts) -> MacPhoneState {
    let joined = facts.directory.paired.last { $0.address == nil && !IntroductionMacs.isMac($0) }
    return MacPhoneState(
      heading: MacIntroductionWords.phone,
      symbol: "ipad.and.iphone",
      title: MacIntroductionWords.scan,
      joined: joined.map { phone in
        let look = window.looks.look(of: phone)
        return MacIntroductionWords.joined(look.shownName(own: phone.name))
      },
      show: PairCodeWords.showCode,
      isEnabled: (window.panel.isSharing || facts.sharingWaits) && window.panel.canShare
    )
  }

  // Those paired, which one found later then never moves, those to pair with, then those that may open this Mac and
  // weren't found.
  private static func macs(_ facts: MacIntroductionFacts, in window: MainFacts) -> [MacDeviceState] {
    let macs = IntroductionMacs(facts.directory, listed: window.macs, shares: facts.shares)
    let opening = window.visit?.row(in: window.macs) ?? window.opening
    let paired = macs.paired.map { mac in
      let isMutual = facts.shares && mac.mayConnectHere
      let opens = isMutual ? MacIntroductionWords.opensBoth : MacIntroductionWords.opensHere
      return known(mac, as: opens, end: .paired, looks: window.looks)
    }
    let toPair = macs.found.map { mac in
      let key = mac.address.flatMap { facts.directory.key(at: $0) }
      return toPair(mac, isLetIn: key.map(macs.letIn.contains) == true, opening: opening, in: window)
    }
    let away = macs.away.map {
      known($0, as: MacIntroductionWords.canOpenThisMac, end: .none, looks: window.looks)
    }
    return paired + toPair + away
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

  // While no Mac is found the looks go on by themselves, so it says so between two of them too, and the spinner never
  // blinks. With Local Network off they find no Mac but where Tailscale is asked as well, so else it says nothing.
  private static func look(_ facts: MacIntroductionFacts, isEmpty: Bool, in window: MainFacts) -> LookAgainState? {
    guard facts.lastLook != .refused || facts.hasTailscale else {
      return nil
    }
    var window = window
    window.looking = window.looking || isEmpty
    return MainPresenter.lookAgain(window)
  }

  // Why a Mac isn't there: none is found yet, or Local Network is off, which it says under the Macs there too.
  private static func notice(_ facts: MacIntroductionFacts, isEmpty: Bool) -> MacDevicesState.Notice? {
    let words = MacIntroductionWords.self
    let isRefused = facts.lastLook == .refused
    let line: IntroductionLine? =
      switch (isRefused, facts.hasTailscale) {
      case (true, true): IntroductionLine(title: words.cantLookHere, detail: words.cantLookHereDetail)
      case (true, false): IntroductionLine(title: IntroductionWords.cantLook, detail: words.cantLookDetail)
      case (false, _): isEmpty ? IntroductionLine(title: words.looking, detail: words.lookingDetail) : nil
      }
    return line.map { MacDevicesState.Notice(symbol: "wifi.exclamationmark", line: $0, isLooking: !isRefused) }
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
