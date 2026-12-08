import EchoFront
import EchoLink
import EchoUI
import Foundation
import Testing

@testable import EchoMobile

@MainActor
struct MobilePresenterTests {
  private func state(_ macs: [ListedMac], looking: Bool = false) -> MobileMainState {
    MobilePresenter.state(
      macs: macs,
      facts: PageFacts(here: .iPad),
      looks: MacLooks(),
      chosen: nil,
      looking: looking,
      hasKey: true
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
    let found = ListedMac(
      id: "Studio.local",
      name: "Studio",
      address: "Studio.local",
      online: true,
      sharing: true,
      otherKey: false
    )
    var shown = state([found])
    #expect(shown.macs.map(\.id) == ["Studio.local"])
    shown = MobilePresenter.state(
      macs: [found],
      facts: PageFacts(here: .iPad),
      looks: MacLooks(),
      chosen: .add,
      looking: false,
      hasKey: true
    )
    guard case .add(let page) = shown.stage else {
      Issue.record("the add page didn't show")
      return
    }
    #expect(page.macs.map(\.id) == ["Studio.local"])
    #expect(page.macs.first?.canOpen == true)
    #expect(page.pair == MobileWords.pair)
  }
}
