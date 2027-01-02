import EchoModel
import Testing

struct StageStatePressTests {
  private func page(canOpen: Bool = true, look: LookAgainState? = nil) -> StageState {
    .mac(
      MacPageState(
        id: "studio",
        symbol: "macstudio",
        badge: nil,
        name: "Studio",
        line: "On this network",
        open: "Open",
        canOpen: canOpen,
        look: look,
        isDimmed: false,
        note: nil,
        edit: nil
      )
    )
  }

  @Test("a page's press does what its button does, and nothing while that can't be pressed or there is none")
  func press() {
    let look = LookAgainState(title: "Look Again", isLooking: false)
    let looking = LookAgainState(title: "Looking…", isLooking: true)
    let pair = { (look: LookAgainState?) in StageState.pair(PairPageState(title: "", line: "", look: look)).press }
    #expect(page().press == .open(id: "studio"))
    #expect(page(canOpen: false).press == nil)
    #expect(page(canOpen: false, look: look).press == .lookAgain)
    #expect(page(canOpen: false, look: looking).press == nil)
    #expect(pair(look) == .lookAgain)
    #expect(pair(looking) == nil)
    #expect(pair(nil) == nil)
    #expect(StageState.picture.press == nil)
  }

  @Test("the pair page's press pairs with the first device that can be now, and looks again while none can")
  func pressPairs() {
    let look = LookAgainState(title: "Look Again", isLooking: false)
    let mac = { (id: String, canPair: Bool) in
      NearbyMacState(id: id, name: id, detail: "", symbol: "", dot: nil, isDimmed: false, canPair: canPair)
    }
    let page = { (macs: [NearbyMacState], openSettings: String?) in
      let nearby = NearbyMacsState(heading: "", pair: "Pair", macs: macs)
      return PairPageState(title: "", line: "", openSettings: openSettings, look: look, nearby: nearby)
    }
    let (away, desk, den) = (mac("away", false), mac("desk", true), mac("den", true))
    let found = page([away, desk, den], "Open System Settings")
    #expect(found.nearby?.main == "desk")
    #expect(!found.settingsIsMain)
    #expect(StageState.pair(found).press == .open(id: "desk"))
    let none = page([away], "Open System Settings")
    #expect(none.nearby?.main == nil)
    #expect(none.settingsIsMain)
    #expect(StageState.pair(page([away], nil)).press == .lookAgain)
  }

  @Test("a visit's press opens the Mac again where the visit ended with that, and never answers anything else asked")
  func pressAgain() {
    let message = { (action: ViewerEvent, secondary: ViewerEvent) in
      StageState.message(
        ViewerMessage(
          title: "",
          body: "",
          secondary: ViewerAction(title: "", event: secondary),
          action: ViewerAction(title: "", event: action, isDefault: true)
        )
      )
    }
    #expect(message(.again, .close).press == .viewer(.again))
    #expect(message(.pairAgain, .again).press == .viewer(.again))
    #expect(message(.codesMatch, .codesDiffer).press == nil)
  }
}
