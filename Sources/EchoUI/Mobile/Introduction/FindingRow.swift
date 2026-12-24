/// A card of the page that finds a Mac, on iOS, as it is drawn: a Mac found, or, where the first one will be, that Echo
/// looks.
struct FindingRow: Equatable, Identifiable {
  /// Its Pair, titled `title`, which opens `mac` and which Return presses where `takesReturn`.
  struct Pair: Equatable {
    let title: String
    let mac: NearbyMacState
    let takesReturn: Bool
  }

  /// What it is to the page; nil for what stands where Echo looks for the first Mac.
  let id: String?
  /// The SF Symbol on its tile; empty where a spinner stands in its place.
  let symbol: String
  let tile: IntroductionTile.Look
  let title: String
  let detail: String
  var dot: PanelMac.Dot?
  var isDimmed = false
  /// Its button; nil while Echo looks.
  var pair: Pair?
}
