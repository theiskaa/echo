import EchoFront
import EchoLink
import EchoUI

extension HomeRowAction {
  /// What a tap on a Mac's row does while the window is one column wide. A Mac that can be opened opens, under its
  /// row's word; one answering with another key too, as the visit explains. One that didn't answer, is offline or
  /// isn't sharing leads to its page, which says what to do. One never paired leads to its page, where this device's
  /// name stands above Open, until this device has paired with a Mac, and pairs after. One being opened shows the
  /// visit, and one whose visit ended shows how.
  ///
  /// - Parameters:
  ///   - mac: The Mac, as found.
  ///   - row: Its row, from ``MacRowPresenter/row(_:look:opening:visiting:)``.
  ///   - ended: Whether a visit to it ended and still shows how.
  ///   - hasPaired: Whether this device has paired with a Mac.
  /// - Returns: What the tap does.
  static func of(_ mac: ListedMac, row: PanelMac, ended: Bool, hasPaired: Bool) -> HomeRowAction {
    if row.reach == .opening {
      return .busy
    }
    if ended {
      return .page
    }
    if mac.otherKey {
      return .open(row.open)
    }
    if mac.online == false || mac.sharing == false {
      return .page
    }
    if mac.pairedKey == nil {
      return hasPaired ? .open(MobileWords.pair) : .page
    }
    return .open(row.open)
  }
}
