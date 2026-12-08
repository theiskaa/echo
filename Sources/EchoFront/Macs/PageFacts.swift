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
}
