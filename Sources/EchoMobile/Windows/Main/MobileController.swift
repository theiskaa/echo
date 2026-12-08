import EchoFront
import EchoLink
import EchoUI
import Observation
import SwiftUI

/// The iPad's window: the look for the Macs, run each time the scene becomes active and on Look Again, and the row the
/// person chose.
@Observable
final class MobileController {
  // Kept by what stays the same wherever a look finds the Mac.
  private var chosen: Chosen?

  @ObservationIgnored private let device: Result<MobileContainer, LinkError>
  @ObservationIgnored private let search: MacSearch
  @ObservationIgnored private let preferences: MobilePreferences

  /// Creates the controller; nothing is looked for until the scene becomes active.
  ///
  /// - Parameters:
  ///   - device: This iPad's key and paired Macs, or why they couldn't be read.
  ///   - search: The look for the Macs.
  ///   - preferences: The person's choices.
  init(device: Result<MobileContainer, LinkError>, search: MacSearch, preferences: MobilePreferences) {
    self.device = device
    self.search = search
    self.preferences = preferences
  }

  /// What the window draws.
  var state: MobileMainState {
    MobilePresenter.state(
      macs: search.directory.listed,
      facts: facts,
      looks: preferences.looks,
      chosen: chosen,
      looking: search.isLooking,
      hasKey: (try? device.get()) != nil
    )
  }

  /// The scene's phase changed: a look runs as it becomes active, never in the background.
  ///
  /// - Parameter phase: The phase it is in now.
  func enter(_ phase: ScenePhase) {
    if phase == .active {
      lookForMacs()
    }
  }

  /// Does what the person asks.
  ///
  /// - Parameter event: What they did.
  func send(_ event: MobileEvent) {
    switch event {
    case .main(.select(.add)):
      chosen = .add
    case .main(.select(.mac(let id))):
      chosen = search.directory.listed.first { $0.id == id }
        .map { .mac(choiceID: $0.choiceID) }
    case .main(.lookAgain):
      lookForMacs()
    case .main:
      break
    }
  }

  // The paired Macs as kept now, then the look, which isn't started again while one is under way.
  private func lookForMacs() {
    guard case .success(let device) = device else {
      return
    }
    // Unstructured: one short read of the paired list before the look, which runs on its own.
    Task {
      search.paired(await device.store.macs)
      search.look(as: device.identity)
    }
  }

  // What the Macs' pages say beyond their rows.
  private var facts: PageFacts {
    let directory = search.directory
    let routes = directory.listed.compactMap { mac in
      mac.address.flatMap { directory.route(to: $0) }
        .map { (mac.id, $0) }
    }
    return PageFacts(
      here: .iPad,
      unpaired: Set(directory.unpaired.map(\.id)),
      routes: Dictionary(routes, uniquingKeysWith: { first, _ in first }),
      lastOpened: preferences.lastOpened
    )
  }
}
