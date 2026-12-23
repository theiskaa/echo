import SwiftUI

extension MobileIntroductionState {
  /// Whether a Mac is being paired, which has a page of its own over the one it began on.
  var isPairing: Bool {
    if case .pairing = body { true } else { false }
  }

  /// The Macs listed on the page, from the top.
  var rows: [String] {
    body.found.map(\.id)
  }
}

extension MobileIntroductionState.Body {
  /// The Macs found, by their rows.
  var found: [NearbyMacState] {
    if case .found(let macs, _, _, _, _) = self { macs } else { [] }
  }

  /// The cards of the page that finds a Mac, from the top: one that says Echo looks, or one a Mac found.
  var cards: [FindingCard.Face] {
    switch self {
    case .looking(let words, _): [.looking(words)]
    case .found(let macs, let pair, let takesReturn, _, _):
      macs.map { .mac($0, pair: pair, takesReturn: takesReturn) }
    case .nothing, .pairing: []
    }
  }
}
