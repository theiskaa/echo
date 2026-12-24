import EchoFront
import EchoLink
import EchoUI

/// The introduction's pages on iOS: what Echo does, then finding the person's Mac. Until one is found a row says Echo
/// looks, and once a look ended with none, what to do on the Mac stands under it, which no later look takes away. The
/// Macs found are listed with Pair, though one may be someone else's; Local Network off says so on a card, with Open
/// Settings. The foot is always the same: the other ways to add a Mac, and Not Now. Any visit has the page it began on
/// as soon as it has something to say, until it ends the introduction with its picture. Pure.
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
    case .find:
      return find(facts)
    case .use, .allow, .add:
      return nil
    }
  }

  private static func find(_ facts: MobileIntroductionFacts) -> MobileIntroductionState {
    // One a visit found nobody at stays listed until a look asks it again, but isn't found: the page looks for it.
    let unpaired = facts.macs.filter { $0.pairedKey == nil && $0.sharing == true }
    guard unpaired.isEmpty else {
      return found(unpaired, facts)
    }
    return switch facts.last {
    case .refused: cantLook
    case .underWay, .failed: looking(help: MobileIntroductionWords.help)
    // None has ended yet, or it was held while the system's Local Network question waits for its answer.
    case .held, nil: looking(help: nil)
    }
  }

  private static func looking(help: FindingHelpState?) -> MobileIntroductionState {
    MobileIntroductionState(
      frame: finding(title: MobileIntroductionWords.findTitle, line: MobileIntroductionWords.findLine),
      body: .looking(
        IntroductionLine(title: MobileIntroductionWords.looking, detail: MacWords.onThisNetwork),
        help: help
      )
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
    return MobileIntroductionState(
      frame: finding(title: MobileIntroductionWords.found(rows.count), line: MobileIntroductionWords.foundLine),
      body: .found(
        rows,
        pair: IntroductionWords.pair,
        takesReturn: rows.count == 1 && opening == nil,
        notHere: MobileIntroductionWords.notHere,
        look: LookAgainState(
          title: facts.looking ? MacWords.lookingAgain : MacWords.lookAgain,
          isLooking: facts.looking
        )
      )
    )
  }

  // Local Network is off for Echo. A Mac's code scanned, or its Tailscale name typed, works without it over Tailscale,
  // so the foot stays as it is. Return doesn't press Open Settings, which leaves Echo.
  private static var cantLook: MobileIntroductionState {
    MobileIntroductionState(
      frame: finding(title: IntroductionWords.cantLook, line: MobileIntroductionWords.offLine),
      body: .off(MobileIntroductionWords.off)
    )
  }

  // The frame of finding a Mac, whether or not Echo can look: at its foot, the sheet for adding one, and Not Now.
  private static func finding(title: String, line: String) -> IntroductionFrameState {
    IntroductionPresenter.page(
      .find,
      title: title,
      line: line,
      main: IntroductionButton(title: HomeWords.otherWays, event: .introduction(.otherWays)),
      quiet: notNow
    )
  }

  private static var notNow: IntroductionButton {
    IntroductionPresenter.onward(IntroductionWords.notNow, ready: false)
  }
}
