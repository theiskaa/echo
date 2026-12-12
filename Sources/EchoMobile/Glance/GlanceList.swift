import EchoFront
import EchoLink
import Foundation

/// The paired Macs as they show outside the window: each by its id, with the name and icon chosen here, the Mac opened
/// last first and the rest in the order they were paired. For showing, never for dialing: a Mac is opened by what the
/// window's own list says of its id. Pure.
nonisolated enum GlanceList {
  /// The list.
  ///
  /// - Parameters:
  ///   - paired: The paired Macs, in the order they were paired.
  ///   - looks: The names and icons chosen here.
  ///   - lastOpened: When each Mac was last opened, by its ``ListedMac/choiceID``.
  /// - Returns: The Macs, the one opened last first.
  static func macs(paired: [PairedMac], looks: MacLooks, lastOpened: [String: Date]) -> [GlanceMac] {
    let macs = paired.map { mac in
      let look = looks.look(of: mac)
      return GlanceMac(
        id: ListedMac.choiceID(key: mac.key),
        name: look.shownName(own: mac.name),
        symbol: look.shownIcon(own: mac.name).symbol
      )
    }
    let recent = recent(of: macs.map(\.id), lastOpened: lastOpened)
    return macs.filter { $0.id == recent } + macs.filter { $0.id != recent }
  }

  /// The Mac opened last: among the paired Macs, the one opened most lately; with none opened yet, the one paired
  /// first.
  ///
  /// - Parameters:
  ///   - paired: The paired Macs' ids, in the order they were paired.
  ///   - lastOpened: When each Mac was last opened, by its id.
  /// - Returns: Its id; nil with no Mac paired.
  static func recent(of paired: [String], lastOpened: [String: Date]) -> String? {
    let opened = paired.compactMap { id in lastOpened[id].map { (id: id, at: $0) } }
    return opened.max { $0.at < $1.at }?.id ?? paired.first
  }
}
