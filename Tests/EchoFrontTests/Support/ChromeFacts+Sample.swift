import EchoUI

@testable import EchoFront

extension ChromeFacts {
  /// The symbol the Mac visited, "work", is drawn with: a laptop, by its name.
  static let there = "laptopcomputer"
  /// The symbol this Mac, "home iMac", is drawn with.
  static let here = MacIcon.iMac.symbol

  /// What the chrome is drawn from as "home iMac" visits "work": watching, fitted, with each wait already said to have
  /// lasted long enough to show, and a newer Echo to get only on a Mac.
  ///
  /// - Parameters:
  ///   - phase: Where the visit has got to.
  ///   - here: The device it is read on.
  ///   - name: The name chosen here for the Mac visited.
  /// - Returns: The facts.
  static func sample(_ phase: VisitPhase, here: Here = .mac, named name: String = "work") -> ChromeFacts {
    var macs = VisitMacs(own: "work", id: "", thisDevice: "home iMac", looks: MacLooks(), here: here)
    macs.name = name
    return ChromeFacts(
      macs: macs,
      phase: phase,
      mode: .watching,
      scale: .fit,
      showsStats: false,
      connectingShown: true,
      reconnectingShown: true,
      stillWaiting: false,
      passingNote: nil,
      pairAgainFailed: nil,
      routed: false,
      keys: "⌘Esc",
      keysCapped: "⌘ Esc",
      canDownload: here == .mac
    )
  }
}
