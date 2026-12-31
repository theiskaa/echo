import EchoLink
import EchoModel

/// A Mac's row in a list of the person's Macs, as every front end lists it.
package enum MacRowPresenter {
  /// The row.
  ///
  /// - Parameters:
  ///   - mac: The Mac, as found.
  ///   - look: The name and icon the person chose for it.
  ///   - opening: The address of the Mac being opened, if any.
  ///   - visiting: The address of the Mac open here, if any.
  /// - Returns: What the row draws.
  package static func row(_ mac: ListedMac, look: MacLook, opening: String?, visiting: String?) -> PanelMac {
    let name = look.shownName(own: mac.name)
    var row = PanelMac(
      id: mac.id,
      choiceID: mac.choiceID,
      name: name,
      detail: MacWords.looking,
      symbol: look.shownIcon(own: mac.name, device: mac.device ?? .mac).symbol,
      dot: nil,
      hint: nil,
      isDimmed: mac.online == false || mac.isOutOfReach,
      reach: .open,
      // While a Mac is open here, opening another leaves it.
      open: visiting == nil || visiting == mac.id ? MacWords.open : MacWords.switchTo
    )
    switch MacAvailability.of(mac, opening: opening == mac.id, visiting: visiting == mac.id) {
    case .opening:
      (row.detail, row.reach) = (MacWords.connecting, .opening)
    case .visiting:
      (row.detail, row.dot, row.open) = (MacWords.openHere, .open, MacWords.show)
    case .otherKey:
      (row.detail, row.dot, row.open) = (MacWords.otherKey, .caution, MacWords.check)
    case .offline:
      (row.detail, row.hint, row.reach) = (MacWords.offline, MacWords.offlineHint, .closed)
    case .outOfReach:
      row.detail = MacWords.cantReach
    case .notSharing:
      (row.detail, row.hint, row.reach) = (MacWords.sharingOff, MacWords.turnOnSharing, .closed)
    case .sharing:
      (row.detail, row.dot) = (MacWords.ready, .live)
    case .unknown:
      break
    }
    return row
  }

  /// The rows of the Macs listed, each kept with its Mac, in the order listed.
  ///
  /// - Parameters:
  ///   - macs: The Macs, as found.
  ///   - looks: The names and icons the person chose.
  ///   - opening: The address of the Mac being opened, if any.
  ///   - visiting: The address of the Mac open here, if any.
  /// - Returns: Each Mac with its row.
  package static func rows(_ macs: [ListedMac], looks: MacLooks, opening: String?, visiting: String?) -> [ListedRow] {
    macs.map { mac in
      ListedRow(mac: mac, row: row(mac, look: looks.look(of: mac), opening: opening, visiting: visiting))
    }
  }
}
