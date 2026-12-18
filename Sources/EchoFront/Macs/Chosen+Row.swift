import EchoLink
import EchoModel

extension Chosen {
  /// The row chosen: the person's choice while it is still listed, wherever a look found it, else the first Mac,
  /// else none.
  ///
  /// - Parameters:
  ///   - chosen: The person's choice.
  ///   - macs: The Macs listed.
  /// - Returns: The row, a Mac by its row's id.
  package static func row(_ chosen: Chosen?, in macs: [ListedMac]) -> SidebarItem? {
    if chosen == .add {
      return .add
    }
    if case .mac(let choice) = chosen, let mac = macs.first(where: { $0.choiceID == choice }) {
      return .mac(mac.id)
    }
    return macs.first.map { .mac($0.id) }
  }
}
