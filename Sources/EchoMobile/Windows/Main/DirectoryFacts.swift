import EchoFront
import EchoLink

/// What the window knows of the Macs: those listed as found, those paired with the routes kept for each, what their
/// pages say beyond their rows, the names shown, whether a look is under way or found Local Network off, and whether
/// this device's key and its paired Macs were read.
nonisolated struct DirectoryFacts {
  /// The Macs listed, as found.
  var macs: [ListedMac]
  /// The paired Macs, with the routes kept for each.
  var paired: [PairedMac]
  /// What the Macs' pages say beyond their rows.
  var pages: PageFacts
  /// The names shown.
  var looks: MacLooks
  /// Whether a look is under way.
  var looking = false
  /// Whether Local Network is off for Echo, as a look last found it.
  var localNetworkOff = false
  /// Whether a look has heard the visited Mac since the visit ended with nothing answering.
  var heardAgain = false
  /// Whether this device's key was read; without it nothing can be found or opened.
  var hasKey = true
  /// Whether the paired Macs have been read since the window opened; until they have, nothing is chosen and nothing
  /// stands on the page.
  var pairedRead = true

  /// Whether a way to a paired Mac over Tailscale is kept, which reaches it away from its network.
  ///
  /// - Parameter choiceID: The Mac's ``ListedMac/choiceID``.
  /// - Returns: Whether one is.
  func hasRoute(to choiceID: String) -> Bool {
    paired.contains { $0.choiceID == choiceID && !$0.routes.isEmpty }
  }

  /// Whether nothing answered a visit because Local Network is off for Echo: its Mac was dialled at its name on this
  /// network, with no way to it over Tailscale kept.
  ///
  /// - Parameter visit: The visit.
  /// - Returns: Whether that is why.
  func localNetworkHid(_ visit: VisitShown) -> Bool {
    localNetworkOff && visit.unanswered && !hasRoute(to: visit.choiceID)
      && visit.address.lowercased()
        .hasSuffix(MacRoute.localSuffix)
  }
}
