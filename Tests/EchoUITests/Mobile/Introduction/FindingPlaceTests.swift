import Testing

@testable import EchoUI

struct FindingPlaceTests {
  private typealias Shown = MobileIntroductionState.Body

  private let looking = Shown.looking(
    IntroductionLine(title: "Looking for your devices…", detail: "On this network"),
    help: nil
  )

  private func found(_ macs: String...) -> Shown {
    let rows = macs.map {
      NearbyMacState(id: $0, name: $0, detail: "", symbol: "", dot: nil, isDimmed: false, canPair: true)
    }
    let look = LookAgainState(title: "Look Again", isLooking: false)
    return .found(rows, pair: "Pair", takesReturn: false, notHere: "Don't see yours?", look: look)
  }

  // What each card is to the page as it shows one thing after another; nil is the row that says Echo looks.
  private func cards(_ pages: Shown...) -> [[String?]] {
    var place = FindingPlace()
    return pages.map { shown in
      place = place.once(showing: shown)
      return shown.cards(in: place)
        .map(\.id)
    }
  }

  @Test("the first Mac found takes the looking row's place and keeps it in any order, and every other Mac has its own")
  func takesThePlace() {
    let ids = cards(looking, found("Studio"), found("Desk", "Studio"), looking, found("Desk", "Studio"))
    #expect(ids == [[nil], [nil], ["Desk", nil], [nil], [nil, "Studio"]])
  }

  @Test("no other Mac takes the place of the first one found as that one goes, nor of a row that never showed")
  func leavesThePlace() {
    let ids = cards(looking, found("Studio", "Desk"), found("Desk"))
    #expect(ids == [[nil], [nil, "Desk"], ["Desk"]])
    #expect(cards(found("Studio", "Desk"), found("Desk")) == [["Studio", "Desk"], ["Desk"]])
  }
}
