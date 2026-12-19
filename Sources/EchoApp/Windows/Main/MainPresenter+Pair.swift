import EchoFront
import EchoLink
import EchoUI

extension MainPresenter {
  /// The pair page: this Mac's card for an iPhone or iPad, and the Macs found nearby that this one isn't paired with.
  ///
  /// - Parameter facts: What the window draws from, with the rows as the visit marks its own.
  /// - Returns: What the page draws.
  static func pair(_ facts: MainFacts) -> PairPageState {
    let panel = facts.panel
    let macs = panel.macs
      .filter { facts.pages.unpaired.contains($0.id) }
      .map(nearby)
    return PairPageState(
      card: card(sharing: panel.isSharing, canShare: panel.canShare, hasKey: facts.canLook),
      nearby: NearbyMacsState(
        heading: MainWords.nearbyMacs,
        pair: MainWords.pairMac,
        macs: macs,
        note: macs.isEmpty ? note(facts) : nil
      )
    )
  }

  // The code is shown on Settings' sheet, which leaves itself out of the picture this Mac shares: this window is the
  // one a visit shows another Mac in, so a code never draws here.
  private static func card(sharing: Bool, canShare: Bool, hasKey: Bool) -> PairCardState {
    let action: PairCardAction? =
      if !canShare || !hasKey {
        nil
      } else if sharing {
        PairCardAction(title: PairCodeWords.showCode, kind: .showCode)
      } else {
        PairCardAction(title: PairCodeWords.turnOn, kind: .turnOn)
      }
    return PairCardState(
      title: SettingLabelWords.pairIPhoneOrIPad,
      line: hasKey
        ? (sharing ? MainWords.pairLine : PairCodeWords.sharingOff) : LinkError.identityUnavailable.description,
      action: action
    )
  }

  private static func nearby(_ row: PanelMac) -> NearbyMacState {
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

  private static func note(_ facts: MainFacts) -> NearbyNoteState {
    if facts.looking {
      return NearbyNoteState(line: MainWords.lookingForMacs, isLooking: true, action: nil)
    }
    if facts.canLook {
      return NearbyNoteState(
        line: MainWords.noMacsLine,
        isLooking: false,
        action: NearbyNoteAction(title: MacWords.lookAgain, kind: .lookAgain)
      )
    }
    return NearbyNoteState(
      line: MainWords.noKeyLine,
      isLooking: false,
      action: nil
    )
  }
}
