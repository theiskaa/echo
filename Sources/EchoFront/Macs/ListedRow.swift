import EchoLink
import EchoModel

/// A Mac as listed, with its row, kept together through a draw so neither is looked up again by the other's id.
package struct ListedRow: Equatable {
  /// The Mac, as found.
  package let mac: ListedMac
  /// Its row, from ``MacRowPresenter/row(_:look:opening:visiting:)``.
  package let row: PanelMac

  /// Creates the pair.
  ///
  /// - Parameters:
  ///   - mac: The Mac, as found.
  ///   - row: Its row.
  package init(mac: ListedMac, row: PanelMac) {
    self.mac = mac
    self.row = row
  }
}
