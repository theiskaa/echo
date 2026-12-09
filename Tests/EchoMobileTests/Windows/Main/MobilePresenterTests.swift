import EchoFront
import EchoLink
import EchoTestSupport
import EchoUI
import EchoWire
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

  private let studioKey = KeyHash(bytes: Data("Studio".utf8))

  private func state(
    _ macs: [ListedMac],
    paired: [PairedMac] = [],
    chosen: Chosen? = nil,
    looking: Bool = false,
    foundNearby: Bool? = nil,
    name: String? = nil,
    visit: VisitShown? = nil
  ) -> MobileMainState {
    MobilePresenter.state(
      macs: macs,
      paired: paired,
      facts: PageFacts(here: .iPad),
      looks: MacLooks(),
      chosen: chosen,
      looking: looking,
      foundNearby: foundNearby,
      hasKey: true,
      visit: visit,
      name: name,
      typed: "",
      front: .list,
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

  @Test("a look that found no Mac on this network says where to turn Local Network on")
  func noneNearbySaysLocalNetwork() {
    guard case .add(let none) = state([], foundNearby: false).stage,
      case .add(let found) = state([], foundNearby: true).stage,
      case .add(let looking) = state([], looking: true, foundNearby: false).stage,
      case .add(let unlooked) = state([]).stage
    else {
      Issue.record("the add page didn't show")
      return
    }
    #expect(none.localNetwork == MobileWords.noneNearby)
    #expect([found, looking, unlooked].allSatisfy { $0.localNetwork == nil })
  }

  @Test("the name field shows until the first pairing")
  func nameFieldUntilPaired() {
    let paired = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    let chosen = Chosen.mac(choiceID: "Studio.local")
    guard case .add(let add) = state([studio], chosen: .add).stage,
      case .mac(_, let naming, _) = state([studio], chosen: chosen, name: "Maya's iPad").stage,
      case .add(let addPaired) = state([studio], paired: [paired], chosen: .add).stage,
      case .mac(_, let namingPaired, _) = state([studio], paired: [paired], chosen: chosen, name: "Maya's iPad").stage
    else {
      Issue.record("the pages didn't show")
      return
    }
    #expect(add.naming == NameFieldState(label: MobileWords.yourMacSees, text: "", placeholder: MobileWords.iPad))
    #expect(naming == NameFieldState(label: MobileWords.seesAs("Studio"), text: "Maya's iPad", placeholder: "iPad"))
    #expect(addPaired.naming == nil)
    #expect(namingPaired == nil)
  }

  @Test("a visit to a name typed shows on the page for adding a Mac, also once a look lists its Mac")
  func typedVisitOnAddPage() {
    let chrome = ViewerPresenter.chrome(
      macs: VisitMacs(own: "Studio", id: studio.choiceID, thisMac: MobileWords.iPad, looks: MacLooks(), here: .iPad),
      phase: .waiting(SampleCode.code, matched: false),
      mode: .watching,
      scale: .fit,
      showsStats: false,
      connectingShown: true,
      reconnectingShown: false,
      stillWaiting: false,
      passingNote: nil,
      pairAgainFailed: nil,
      routed: false,
      keys: "",
      keysCapped: ""
    )
    let visit = VisitShown(
      address: "studio",
      choiceID: studio.choiceID,
      serial: 1,
      chrome: chrome,
      letIn: false,
      ended: false,
      onStage: false,
      pulse: 0,
      typed: true
    )
    let shown = state([studio], chosen: .add, visit: visit)
    #expect(shown.selected == .add)
    #expect(shown.bar != nil)
  }

  @Test("a paired Mac with no route says how to get one")
  func noRouteAway() throws {
    var away = studio
    (away.online, away.sharing, away.pairedKey) = (nil, false, studioKey)
    var paired = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    let chosen = Chosen.mac(choiceID: away.choiceID)
    guard case .mac(let page, _, let addByName) = state([away], paired: [paired], chosen: chosen).stage else {
      Issue.record("the Mac's page didn't show")
      return
    }
    #expect(page.note == MobileWords.noRouteAway("Studio"))
    #expect(addByName == MobileWords.addByName)
    paired.routes = [try #require(TailnetRoute(.ipv4, bytes: [100, 101, 102, 103]))]
    guard case .mac(let routed, _, let routedAddByName) = state([away], paired: [paired], chosen: chosen).stage else {
      Issue.record("the Mac's page didn't show")
      return
    }
    #expect(routed.note == MacWords.notOpened(.iPad))
    #expect(routedAddByName == nil)
  }
}
