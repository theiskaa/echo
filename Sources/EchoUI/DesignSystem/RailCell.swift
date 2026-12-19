/// A cell of the rail's keys' card (``RailKeys``): the key the person's page puts there and the one the shortcut keys'
/// page puts there, either empty where its page is the shorter. A key the same on both, as More or a left card's key,
/// stays as More swaps the pages.
struct RailCell: Equatable {
  /// The person's key here.
  var mine: KeyRowKey?
  /// The shortcut key here.
  var shortcut: KeyRowKey?
}
