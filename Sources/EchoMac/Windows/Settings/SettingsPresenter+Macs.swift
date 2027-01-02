import EchoFront
import EchoLink
import EchoUI

extension SettingsPresenter {
  /// Devices: every paired device as a card, in the name and icon chosen for it, or how one gets there.
  ///
  /// - Parameter facts: What Settings draws from.
  /// - Returns: The page.
  static func macsPage(_ facts: SettingsFacts) -> MacsPageState {
    let rows = facts.macs.map { row($0, isOpen: $0.rowID == facts.openHere, looks: facts.looks) }
    return MacsPageState(
      title: SettingsWords.pairedDevices,
      pair: canPair(facts) ? PairCodeWords.menu : nil,
      macs: rows,
      footnote: facts.macs.contains(where: \.mayConnectHere) ? SettingsWords.mayNote : nil,
      empty: NoDevicesState(
        title: SettingsWords.noMacs,
        detail: SettingsWords.noMacsDetail,
        pair: PairCodeWords.menu,
        isEnabled: canPair(facts)
      )
    )
  }

  private static func row(_ mac: PairedMac, isOpen: Bool, looks: MacLooks) -> PairedMacState {
    let look = looks.look(of: mac)
    let name = look.shownName(own: mac.name)
    return PairedMacState(
      id: mac.rowID,
      name: name,
      symbol: look.shownIcon(own: mac.name, device: mac.device)
        .symbol,
      detail: mac.mayConnectHere ? SettingsWords.opensWithoutAsking : SettingsWords.hasToAsk,
      chips: chips(mac),
      note: mac.mayConnectHere ? nil : SettingsWords.choosesWhenAsked,
      opened: opened(mac),
      menuLabel: SettingsWords.more(name),
      forgets: forgets(mac, isOpen: isOpen, named: name)
    )
  }

  // What it may do here: control, without which it only watches, hear, and unlock, which only one that may control can.
  // A device that has to ask may do nothing until it is let in, which is asked then.
  private static func chips(_ mac: PairedMac) -> [PairedMacState.Chip] {
    guard mac.mayConnectHere else {
      return []
    }
    let hears = mac.mayHear == true
    var chips = [
      PairedMacState.Chip(
        symbol: SettingsRowSymbols.control,
        title: SettingsWords.control,
        isOn: mac.mayControl,
        event: .letControl(mac.rowID, !mac.mayControl)
      ),
      PairedMacState.Chip(
        symbol: SettingsRowSymbols.sound,
        title: SettingsWords.sound,
        isOn: hears,
        event: .letHear(mac.rowID, !hears)
      ),
    ]
    if mac.mayControl {
      chips.append(
        PairedMacState.Chip(
          symbol: SettingsRowSymbols.unlock,
          title: SettingsWords.unlock,
          isOn: mac.mayUnlock,
          event: .letUnlock(mac.rowID, !mac.mayUnlock)
        )
      )
    }
    return chips
  }

  // Whether this Mac opens it, and where. An iPhone or iPad only views Macs, so its menu doesn't say it isn't opened.
  private static func opened(_ mac: PairedMac) -> String? {
    if let address = mac.address {
      return mac.mayConnectHere ? SettingsWords.opensToo(address) : SettingsWords.opens(address)
    }
    return MacIcon.macs.contains(.shown(mac.device, named: mac.name)) ? SettingsWords.notOpened : nil
  }

  // The ways its pairing ends, each asked first; the Mac open here is left first where it is no longer to be opened.
  private static func forgets(_ mac: PairedMac, isOpen: Bool, named name: String) -> [MacForgetState] {
    let lettingIn = MacForgetState(
      title: SettingsWords.dontLetOpen,
      question: SettingsWords.dontLetOpenQuestion(name),
      detail: SettingsWords.dontLetOpenDetail,
      confirm: SettingsWords.dontLetIt,
      event: .forget(mac.rowID)
    )
    let stops = SettingsWords.stopOpeningDetail(name)
    let opening = MacForgetState(
      title: SettingsWords.stopOpening,
      question: SettingsWords.stopOpeningQuestion(name),
      detail: isOpen ? MainWords.leavesFirst(name, then: stops) : stops,
      confirm: SettingsWords.stopOpeningIt,
      event: .forgetOpened(mac.rowID)
    )
    return (mac.mayConnectHere ? [lettingIn] : []) + (mac.address != nil ? [opening] : [])
  }
}
