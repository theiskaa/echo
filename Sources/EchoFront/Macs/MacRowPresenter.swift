import EchoLink
import EchoUI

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
      name: name,
      detail: MacWords.looking,
      symbol: look.shownIcon(own: mac.name).symbol,
      dot: nil,
      hint: nil,
      isDimmed: mac.online == false,
      reach: .open,
      // While a Mac is open here, opening another leaves it.
      open: visiting == nil ? MacWords.open : MacWords.switchTo
    )
    if opening == mac.id {
      (row.detail, row.reach) = (MacWords.connecting, .opening)
    } else if visiting == mac.id {
      (row.detail, row.dot, row.open) = (MacWords.openHere, .open, MacWords.show)
    } else if mac.otherKey {
      (row.detail, row.dot, row.open) = (MacWords.otherKey, .caution, MacWords.check)
    } else if mac.online == false {
      (row.detail, row.hint, row.reach) = (MacWords.offline, MacWords.offlineHint, .closed)
    } else if mac.isOutOfReach {
      row.detail = MacWords.cantReach
    } else if mac.sharing == false {
      (row.detail, row.hint, row.reach) = (MacWords.notSharing, MacWords.turnOnSharing(name.inSentence), .closed)
    } else if mac.sharing == true {
      (row.detail, row.dot) = (MacWords.sharing, .live)
    }
    return row
  }
}
