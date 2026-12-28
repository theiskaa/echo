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
    let hasSound = rows.contains { $0.sound != nil }
    return MacsPageState(
      title: SettingsWords.pairedDevices,
      pair: canPair(facts) ? PairCodeWords.menu : nil,
      macs: rows,
      footnote: hasSound ? SettingsWords.menuNote(unlock: rows.contains { $0.unlock != nil }) : nil,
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
    let sound = PairedMacState.Tick(title: SettingsWords.sound, isOn: mac.mayHear == true)
    let unlock = PairedMacState.Tick(title: SettingsWords.unlock, isOn: mac.mayUnlock)
    return PairedMacState(
      id: mac.rowID,
      name: name,
      symbol: look.shownIcon(own: mac.name, device: mac.device)
        .symbol,
      detail: mac.mayConnectHere ? SettingsWords.opensWithoutAsking : SettingsWords.hasToAsk,
      chips: chips(mac),
      may: mac.mayConnectHere
        ? SettingsWords.mayDo(controls: mac.mayControl, unlocks: mac.mayUnlock, hears: mac.mayHear == true) : nil,
      opened: opened(mac),
      menuLabel: SettingsWords.more(name),
      forgets: forgets(mac, isOpen: isOpen, named: name),
      sound: mac.mayConnectHere ? sound : nil,
      unlock: mac.mayConnectHere && mac.mayControl ? unlock : nil
    )
  }

  // What it may do here, each on or off: control, or watch for one let in only to watch, then hear, then unlock, which
  // only one that may control can. All are off for a device that has to ask.
  private static func chips(_ mac: PairedMac) -> [PairedMacState.Chip] {
    let letIn = mac.mayConnectHere
    return [
      PairedMacState.Chip(
        symbol: mac.mayControl ? SettingsRowSymbols.control : SettingsRowSymbols.watch,
        title: mac.mayControl ? SettingsWords.control : SettingsWords.watch,
        isOn: letIn
      ),
      PairedMacState.Chip(
        symbol: SettingsRowSymbols.sound,
        title: SettingsWords.sound,
        isOn: letIn && mac.mayHear == true
      ),
      PairedMacState.Chip(
        symbol: SettingsRowSymbols.unlock,
        title: SettingsWords.unlock,
        isOn: letIn && mac.mayControl && mac.mayUnlock
      ),
    ]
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
