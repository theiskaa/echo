/// A row under the Macs' heading on the introduction's last page, as it is drawn: a Mac, or why one isn't there.
struct DeviceRow: Equatable, Identifiable {
  /// What it is to the list.
  var id: String
  let symbol: String
  let tile: IntroductionTile.Look
  let title: String
  let detail: String
  var dot: PanelMac.Dot?
  var isDimmed = false
  /// The Mac its Pair opens; nil for a row without Pair.
  var pairs: NearbyMacState?
  /// Whether that Pair is the page's main button.
  var isMain = false
  /// Whether it ends in that it is paired.
  var isPaired = false
}
