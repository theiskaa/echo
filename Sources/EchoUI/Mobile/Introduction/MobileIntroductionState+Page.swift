import SwiftUI

extension MobileIntroductionState {
  /// Whether a Mac is being paired, which has a page of its own over the one it began on.
  var isPairing: Bool {
    if case .pairing = body { true } else { false }
  }

  /// Whether the page's middle is in two halves, to stand beside each other in a wide room.
  var inHalves: Bool {
    if case .onMac = body { true } else { false }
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
}
