import EchoFront
import EchoLink

/// A paired Mac the person gave its own way of pointing, for Settings › Touch.
nonisolated struct MacPointing: Equatable {
  /// Its ``ListedMac/choiceID``, which its way is kept by.
  let choiceID: String
  /// Its row's id.
  let id: String
  /// Its name, as this device shows it.
  let name: String
  /// Its way.
  let way: TouchMode
  /// Whether it is the Mac open now, whose page can't be opened over the visit.
  let isOpen: Bool

  /// The Macs with their own way, in the order they are listed.
  ///
  /// - Parameters:
  ///   - macs: The Macs listed.
  ///   - picks: The person's picks, by ``ListedMac/choiceID``.
  ///   - looks: What the person named the Macs.
  ///   - visit: The visit, if there is one.
  /// - Returns: Those paired and picked for.
  static func of(
    _ macs: [ListedMac],
    picks: [String: TouchMode],
    looks: MacLooks,
    visit: VisitShown?
  ) -> [MacPointing] {
    macs.compactMap { mac in
      guard mac.pairedKey != nil, let way = picks[mac.choiceID] else {
        return nil
      }
      return MacPointing(
        choiceID: mac.choiceID,
        id: mac.id,
        name: name(mac, looks: looks),
        way: way,
        isOpen: visit.map { !$0.ended && $0.visits(mac) } ?? false
      )
    }
  }

  private static func name(_ mac: ListedMac, looks: MacLooks) -> String {
    let look = looks.look(mac.choiceID)
    return look.shownName(own: mac.name)
  }
}
