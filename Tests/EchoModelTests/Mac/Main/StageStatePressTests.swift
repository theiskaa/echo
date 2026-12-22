import EchoModel
import Testing

struct StageStatePressTests {
  private func page(canOpen: Bool = true, look: MacPageLookState? = nil) -> StageState {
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

  @Test("a page's press does what its button does, and nothing while that can't be pressed or no Mac's page shows")
  func press() {
    #expect(page().press == .open(id: "studio"))
    #expect(page(canOpen: false).press == nil)
    #expect(page(canOpen: false, look: MacPageLookState(title: "Look Again", isLooking: false)).press == .lookAgain)
    #expect(page(canOpen: false, look: MacPageLookState(title: "Looking…", isLooking: true)).press == nil)
    #expect(StageState.picture.press == nil)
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
