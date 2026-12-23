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
  /// Whether the last look found Local Network off for Echo.
  var localNetworkOff = false
  /// Whether a look has heard the visited Mac since the visit ended with nothing answering.
  var heardAgain = false
  /// Whether this device's key was read; without it nothing can be found or opened.
  var hasKey = true
  /// Whether the paired Macs have been read since the window opened; until they have, nothing is chosen and nothing
  /// stands on the page.
  var pairedRead = true
}
