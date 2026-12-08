import EchoFront
import EchoLink
import EchoUI
import Foundation
import Testing

@testable import EchoMobile

@MainActor
struct MobilePresenterTests {
  private let studio = ListedMac(
    id: "Studio.local",
    name: "Studio",
    address: "Studio.local",
    online: true,
    sharing: true,
    otherKey: false
  )

  private func state(
    _ macs: [ListedMac],
    chosen: Chosen? = nil,
    looking: Bool = false,
    naming: String? = nil
  ) -> MobileMainState {
    MobilePresenter.state(
      macs: macs,
      facts: PageFacts(here: .iPad),
      looks: MacLooks(),
      chosen: chosen,
      looking: looking,
      hasKey: true,
      visit: nil,
      naming: naming,
      settings: nil
    )
  }

  @Test("the add page shows when no Mac is known")
  func addPageFirst() {
    let shown = state([], looking: true)
    #expect(shown.selected == .add)
    guard case .add(let page) = shown.stage else {
      Issue.record("the add page didn't show")
      return
    }
    #expect(page.isLooking)
    #expect(page.lookAgain == nil)
  }

  @Test("a Mac found on this network is listed with Pair")
  func foundMacPairs() {
    var shown = state([studio])
    #expect(shown.macs.map(\.id) == ["Studio.local"])
    shown = state([studio], chosen: .add)
    guard case .add(let page) = shown.stage else {
      Issue.record("the add page didn't show")
      return
    }
    #expect(page.macs.map(\.id) == ["Studio.local"])
    #expect(page.macs.first?.canOpen == true)
    #expect(page.pair == MobileWords.pair)
  }

  @Test("the name field shows until the first pairing")
  func nameFieldUntilPaired() {
    guard case .add(let add) = state([studio], chosen: .add, naming: "").stage,
      case .mac(_, let naming) = state([studio], chosen: .mac(choiceID: "Studio.local"), naming: "Maya's iPad").stage
    else {
      Issue.record("the pages didn't show")
      return
    }
    #expect(add.naming == NameFieldState(label: MobileWords.yourMacSees, text: "", placeholder: MobileWords.iPad))
    #expect(naming == NameFieldState(label: MobileWords.seesAs("Studio"), text: "Maya's iPad", placeholder: "iPad"))
    guard case .mac(_, let paired) = state([studio], chosen: .mac(choiceID: "Studio.local")).stage else {
      Issue.record("the Mac's page didn't show")
      return
    }
    #expect(paired == nil)
  }
}
