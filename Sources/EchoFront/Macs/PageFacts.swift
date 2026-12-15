import EchoLink
import Foundation

/// What a Mac's page says beyond its row: whether it was ever paired, where it was found, and when it was last opened
/// from this device, with the time and calendar to say it in.
package struct PageFacts {
  /// The device the pages are read on.
  package var here: Here
  /// The ids of the listed Macs never paired with this one.
  package var unpaired: Set<String> = []
  /// Where each listed Mac was found, by its row's id.
  package var routes: [String: MacRoute] = [:]
  /// When each Mac was last opened, by its ``ListedMac/choiceID``.
  package var lastOpened: [String: Date] = [:]
  /// The time now.
  package var now = Date.now
  /// The calendar the words are in.
  package var calendar = Calendar.current

  /// Creates the facts, at the time and calendar now.
  package init(
    here: Here,
    unpaired: Set<String> = [],
    routes: [String: MacRoute] = [:],
    lastOpened: [String: Date] = [:]
  ) {
    self.here = here
    self.unpaired = unpaired
    self.routes = routes
    self.lastOpened = lastOpened
  }

  /// Creates the facts for the Macs a directory lists, at the time and calendar now.
  ///
  /// - Parameters:
  ///   - here: The device the pages are read on.
  ///   - directory: The Macs found and paired.
  ///   - listed: The Macs the directory lists, as the draw already read them.
  ///   - lastOpened: When each Mac was last opened, by its ``ListedMac/choiceID``.
  package init(here: Here, directory: MacDirectory, listed: [ListedMac], lastOpened: [String: Date]) {
    let routes = listed.compactMap { mac in
      mac.address.flatMap { directory.route(to: $0) }
        .map { (mac.id, $0) }
    }
    let unpaired = directory.unpaired(in: listed)
    self.init(
      here: here,
      unpaired: Set(unpaired.map(\.id)),
      routes: Dictionary(routes, uniquingKeysWith: { first, _ in first }),
      lastOpened: lastOpened
    )
  }

  /// When a Mac was last opened from this device, if it was: by its ``ListedMac/choiceID``, else, as for a Mac opened
  /// before it was paired, by its address.
  ///
  /// - Parameter mac: The Mac, as found.
  /// - Returns: When it was last opened.
  package func opened(_ mac: ListedMac) -> Date? {
    lastOpened[mac.choiceID] ?? lastOpened[mac.id]
  }
}
