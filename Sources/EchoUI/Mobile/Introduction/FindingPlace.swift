/// Whose card stands where the page that finds a Mac said Echo looks: the first Mac found takes the row's place, so the
/// one fades to the other where it stands. Every other card is its own Mac's and nobody's else: as a Mac goes its card
/// fades and the rest close up, and in a new order each moves to its new place. Pure.
struct FindingPlace: Equatable {
  private var looks = false
  // The Mac in the row's place, kept while the page lists Macs, also once that Mac has gone, as no other takes it.
  private var taker: String?

  /// The place once the page shows something; the same where it shows that already.
  ///
  /// - Parameter shown: What the page shows now.
  /// - Returns: The place.
  func once(showing shown: MobileIntroductionState.Body) -> FindingPlace {
    var place = FindingPlace()
    switch shown {
    case .looking:
      place.looks = true
    case .found(let macs, _, _, _, _):
      place.taker = looks ? macs.first?.id : taker
    case .nothing, .off, .pairing:
      break
    }
    return place
  }

  /// What a Mac's card is to the page.
  ///
  /// - Parameter mac: The Mac's row.
  /// - Returns: The Mac's own; nil, as the row that says Echo looks has, for the one in its place.
  func id(of mac: String) -> String? {
    mac == taker ? nil : mac
  }
}
