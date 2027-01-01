import EchoFront
import EchoLink
import EchoUI

extension MainPresenter {
  /// The pair page: how another Mac shows up here, or the Macs found nearby that this one isn't paired with and what
  /// to do for one that isn't among them, and the code an iPhone or iPad scans. While Local Network is off for Echo, it
  /// says where to turn that on, in place of what to do on the other Mac. With no key there is nothing to look with, or
  /// show a code for, so it only says why.
  ///
  /// - Parameters:
  ///   - facts: What the window draws from, with the rows as the visit marks its own.
  ///   - isAsked: Whether the person asked for the page.
  /// - Returns: What the page draws.
  static func pair(_ facts: MainFacts, isAsked: Bool) -> PairPageState {
    guard facts.canLook else {
      let line = LinkError.identityUnavailable.description
      return PairPageState(title: MainWords.cantLook, line: line, isAsked: isAsked)
    }
    let rows = apart(facts.panel.macs, facts)
    let macs = rows.nearby.map(nearby)
    return PairPageState(
      title: rows.own.isEmpty && facts.macsKnown == true ? MainWords.pairFirstTitle : MainWords.pairTitle,
      line: line(facts, found: !macs.isEmpty),
      openSettings: facts.localNetworkOff ? MainWords.openSystemSettings : nil,
      // With Macs found, Pair is the thing to do.
      look: lookAgain(facts, isMain: macs.isEmpty && !facts.localNetworkOff),
      nearby: macs.isEmpty
        ? nil : NearbyMacsState(heading: MainWords.nearby, pair: MainWords.pairMac, macs: macs),
      code: code(facts),
      isAsked: isAsked
    )
  }

  private static func line(_ facts: MainFacts, found: Bool) -> String {
    if facts.localNetworkOff {
      MainWords.localNetworkOff
    } else {
      found ? MainWords.notHere : MainWords.addMacLine
    }
  }

  /// Look Again, which says so while a look is under way.
  ///
  /// - Parameters:
  ///   - facts: What the window draws from.
  ///   - isMain: Whether it is its page's one thing to do, once no look is under way.
  /// - Returns: The button.
  static func lookAgain(_ facts: MainFacts, isMain: Bool = false) -> LookAgainState {
    LookAgainState(
      title: facts.looking ? MacWords.lookingAgain : MacWords.lookAgain,
      isLooking: facts.looking,
      isMain: isMain && !facts.looking
    )
  }

  // The code is shown on Settings' sheet, which leaves itself out of the picture this Mac shares: this window is the
  // one a visit shows another Mac in, so a code never draws here.
  private static func code(_ facts: MainFacts) -> PairCodeRowState {
    PairCodeRowState(
      symbol: "iphone",
      title: SettingLabelWords.pairIPhoneOrIPad,
      detail: facts.panel.isSharing ? PairCodeWords.rowDetail : MainWords.sharesThenCode,
      show: PairCodeWords.showCode,
      isEnabled: facts.panel.canShare
    )
  }

  /// A Mac found nearby, as the pair page and the introduction list it, from its row in the sidebar.
  ///
  /// - Parameter row: Its row.
  /// - Returns: The Mac, with Pair while it can be opened.
  static func nearby(_ row: PanelMac) -> NearbyMacState {
    NearbyMacState(
      id: row.id,
      name: row.name,
      detail: row.detail,
      symbol: row.symbol,
      dot: row.dot,
      isDimmed: row.isDimmed,
      canPair: row.canOpen
    )
  }
}
