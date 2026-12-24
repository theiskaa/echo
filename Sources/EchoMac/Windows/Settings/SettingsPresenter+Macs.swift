import EchoFront
import EchoLink
import EchoUI

extension SettingsPresenter {
  /// Macs: every paired Mac on one card, in the name and icon chosen for it.
  ///
  /// - Parameters:
  ///   - macs: The paired Macs.
  ///   - openHere: The one open from here, by its row, if any.
  ///   - looks: The names and icons shown.
  /// - Returns: The page.
  static func macsPage(macs: [PairedMac], openHere: String?, looks: MacLooks) -> MacsPageState {
    let cards = macs.map { card($0, isOpen: $0.rowID == openHere, looks: looks) }
    let hasSound = cards.contains { $0.sound != nil }
    let hasUnlock = cards.contains { $0.unlock != nil }
    return MacsPageState(
      macs: cards,
      empty: SettingsWords.noMacs,
      footnote: hasSound ? SettingsWords.switchesNote(unlock: hasUnlock) : nil
    )
  }

  private static func card(_ mac: PairedMac, isOpen: Bool, looks: MacLooks) -> MacCardState {
    let look = looks.look(of: mac)
    let name = look.shownName(own: mac.name)
    let sound = MacCardState.Switch(
      title: SettingsWords.sound,
      shown: mac.mayHear == true ? SettingsWords.soundOn : SettingsWords.soundOff,
      symbol: SettingsRowSymbols.sound,
      label: SettingsWords.letHear(name),
      isOn: mac.mayHear == true
    )
    let unlock = MacCardState.Switch(
      title: SettingsWords.unlock,
      shown: mac.mayUnlock ? SettingsWords.unlockOn : SettingsWords.unlockOff,
      symbol: SettingsRowSymbols.unlock,
      label: SettingsWords.letUnlock(name),
      isOn: mac.mayUnlock
    )
    return MacCardState(
      id: mac.rowID,
      name: name,
      symbol: look.shownIcon(own: mac.name, device: mac.device)
        .symbol,
      detail: mayDo(mac),
      opened: opened(mac),
      menuLabel: SettingsWords.more(name),
      forgets: forgets(mac, isOpen: isOpen, named: name),
      sound: mac.mayConnectHere ? sound : nil,
      unlock: mac.mayConnectHere && mac.mayControl ? unlock : nil
    )
  }

  private static func mayDo(_ mac: PairedMac) -> String {
    guard mac.mayConnectHere else {
      return SettingsWords.hasToAsk
    }
    return mac.mayControl ? SettingsWords.canControl : SettingsWords.canWatch
  }

  // Whether this Mac opens it, and where. An iPhone or iPad only views Macs, so its card doesn't say it isn't opened.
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
