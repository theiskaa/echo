import EchoFront
import EchoLink
import EchoUI

/// The introduction's pages on iOS: what Echo does, what to do on the Mac first, then finding that Mac. The Macs found
/// are listed with Pair, though one may be someone else's; Local Network off says so, with Open Settings; a look that
/// ended with none says what to do on the Mac while Echo keeps looking, and no later look changes that back; until
/// then Echo is about to look, or looks. Each of these has a way on: scanning a code, or where the device can't, the
/// other ways to add a Mac, and always Not Now. Any visit has the page it began on as soon as it has something to say,
/// until it ends the introduction with its picture. Pure.
enum MobileIntroductionPresenter {
  /// The page.
  ///
  /// - Parameter facts: Where the person is, what a look found, and the visit.
  /// - Returns: What it draws; nil once the visit ends the introduction, so it never stands over a picture, and for a
  ///   page only the Mac has.
  static func state(_ facts: MobileIntroductionFacts) -> MobileIntroductionState? {
    if let visit = facts.visit {
      guard !visit.endsIntroduction else {
        return nil
      }
      if let (frame, message) = IntroductionPresenter.pairing(visit, on: facts.step) {
        return MobileIntroductionState(frame: frame, body: .pairing(message))
      }
    }
    switch facts.step {
    case .welcome:
      return MobileIntroductionState(
        frame: IntroductionPresenter.welcome(line: MobileIntroductionWords.welcomeLine(facts.here))
      )
    case .onMac:
      return onMac(facts.here)
    case .find:
      return find(facts)
    case .use, .allow, .add:
      return nil
    }
  }

  private static func onMac(_ here: Here) -> MobileIntroductionState {
    MobileIntroductionState(
      frame: IntroductionPresenter.page(
        .onMac,
        title: MobileIntroductionWords.onMacTitle,
        line: MobileIntroductionWords.onMacLine(here),
        main: IntroductionPresenter.onward(IntroductionWords.next, ready: true)
      ),
      body: .onMac(
        steps: MobileIntroductionWords.steps,
        menu: MobileIntroductionWords.menu,
        get: IntroductionWords.getEcho
      )
    )
  }

  private static func find(_ facts: MobileIntroductionFacts) -> MobileIntroductionState {
    // One a visit found nobody at stays listed until a look asks it again, but isn't found: the page looks for it.
    let unpaired = facts.macs.filter { $0.pairedKey == nil && $0.sharing == true }
    guard unpaired.isEmpty else {
      return found(unpaired, facts)
    }
    return switch facts.last {
    case .refused:
      cantLook
    case .underWay, .failed:
      MobileIntroductionState(
        frame: finding(
          .looking,
          title: MobileIntroductionWords.noneTitle,
          line: MobileIntroductionWords.noneLine(scans: facts.canScan),
          scans: facts.canScan
        ),
        body: .noneYet(steps: MobileIntroductionWords.steps)
      )
    case .held, nil:
      MobileIntroductionState(frame: firstLook(facts))
    }
  }

  // Until a look has said anything. The mark waits out of sight while the system's Local Network question may be over
  // the page, rather than look out from behind it.
  private static func firstLook(_ facts: MobileIntroductionFacts) -> IntroductionFrameState {
    guard facts.looking, facts.isActive else {
      return finding(
        .hidden,
        title: MobileIntroductionWords.askingTitle,
        line: MobileIntroductionWords.askingLine(scans: facts.canScan),
        scans: facts.canScan
      )
    }
    return finding(
      .looking,
      title: MobileIntroductionWords.lookingTitle,
      line: MobileIntroductionWords.lookingLine,
      scans: facts.canScan
    )
  }

  // The Macs found. Pressing one's Pair begins a visit, which says nothing for its first moments: until it does, that
  // Mac's row says it connects and no Pair can be pressed again.
  private static func found(_ macs: [ListedMac], _ facts: MobileIntroductionFacts) -> MobileIntroductionState {
    let opening = facts.visit?.row(in: facts.macs)
    let rows = macs.map { mac in
      let row = MacRowPresenter.row(mac, look: facts.looks.look(of: mac), opening: opening, visiting: nil)
      return NearbyMacState(
        id: row.id,
        name: row.name,
        detail: row.isOpening ? row.detail : MacWords.onThisNetwork,
        symbol: row.symbol,
        dot: row.dot,
        isDimmed: row.isDimmed,
        canPair: row.canOpen && opening == nil
      )
    }
    let isOne = rows.count == 1
    return MobileIntroductionState(
      frame: finding(
        .still,
        title: isOne ? MobileIntroductionWords.foundOne : MobileIntroductionWords.foundSome,
        line: MobileIntroductionWords.foundLine,
        scans: facts.canScan
      ),
      body: .found(
        rows,
        pair: IntroductionWords.pair,
        takesReturn: isOne && opening == nil,
        notHere: MobileIntroductionWords.notHere,
        look: LookAgainState(
          title: facts.looking ? MacWords.lookingAgain : MacWords.lookAgain,
          isLooking: facts.looking
        )
      )
    )
  }

  // Local Network is off for Echo. Return doesn't press Open Settings, which leaves Echo.
  private static var cantLook: MobileIntroductionState {
    MobileIntroductionState(
      frame: IntroductionPresenter.page(
        .find,
        mark: .still,
        title: IntroductionWords.cantLook,
        line: MobileWords.localNetworkOff,
        main: IntroductionButton(
          title: MobileWords.openSettings,
          event: .introduction(.openSystemSettings),
          isProminent: true
        ),
        quiet: notNow
      )
    )
  }

  // The frame of finding a Mac while Echo can look: at its foot, the sheet for adding one, and Not Now.
  private static func finding(
    _ mark: IntroductionFrameState.Mark,
    title: String,
    line: String,
    scans: Bool
  ) -> IntroductionFrameState {
    IntroductionPresenter.page(
      .find,
      mark: mark,
      title: title,
      line: line,
      main: IntroductionButton(
        title: scans ? MobileIntroductionWords.scanInstead : HomeWords.otherWays,
        event: .introduction(.scan)
      ),
      quiet: notNow
    )
  }

  private static var notNow: IntroductionButton {
    IntroductionPresenter.onward(IntroductionWords.notNow, ready: false)
  }
}
