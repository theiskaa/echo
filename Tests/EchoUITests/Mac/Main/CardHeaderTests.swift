#if os(macOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct CardHeaderTests {
    // How wide a view draws itself in a room of a width.
    private static func width(_ view: some View, in room: CGFloat = 2000) -> CGFloat {
      let host = NSHostingController(rootView: view)
      return host.sizeThatFits(in: CGSize(width: room, height: WindowChrome.titleBand))
        .width
    }

    @Test(
      "in the least window the header fits its card beside the window buttons, however long the Mac's name",
      arguments: ["Studio", "The Studio Mac in the Office on the Third Floor"],
      [0, MainLayout.sidebarWidth]
    )
    func leastWindow(name: String, hold: CGFloat) {
      var header = PreviewStates.headerOnStage
      header.name = name
      let card = MainLayout.leastSize.width - WindowChrome.cardInset * 2
      let drawn = CardHeader(header: header, leading: PreviewStates.headerBesideToggle, hold: hold, onStage: false) {
        _ in
      }
      #expect(Self.width(drawn, in: card) == card)
    }

    @Test("controls that don't all fit fold into one round one beside Watch and Control, by words, then by symbols")
    func folds() {
      let state = PreviewStates.controlling
      let controls = HeaderControls(state: state, pulse: 0) { _ in }
      let folded = MainLayout.controlGap + ViewerLayout.control
      let words = Self.width(ModeSegments(state: state, pulse: 0) { _ in }) + folded
      let symbols = Self.width(ModeSegments(state: state, pulse: 0, iconsOnly: true) { _ in }) + folded
      let whole = Self.width(controls)
      #expect(whole > words && words > symbols)
      #expect(Self.width(controls, in: whole - 1) == words)
      #expect(Self.width(controls, in: words - 1) == symbols)
    }

    @Test("a button in the header keeps its words whole, however little room it has")
    func capsule() {
      let button = Button("Disconnect") {}
        .buttonStyle(.headerCapsule)
      #expect(Self.width(button, in: 1) == Self.width(button))
    }

    @Test(
      "where the Mac stands isn't cut in the Mac's window: with no room for its words, its dot stands alone",
      arguments: [("Studio", "Controlling"), ("Mac mini", "Watching")]
    )
    func dropsState(name: String, status: String) {
      var header = PreviewStates.headerOnStage
      (header.name, header.status) = (name, status)
      var wordless = header
      wordless.status = ""
      let title = HeaderTitle(header: header, dropsState: true)
      let whole = Self.width(title)
      let alone = Self.width(HeaderTitle(header: wordless, dropsState: true))
      #expect(whole > alone)
      #expect(Self.width(title, in: whole) == whole)
      #expect(Self.width(title, in: whole - 1) == alone)
    }

    @Test("words held back as the sidebar moves are drawn in the narrower room, and stay as wide as at rest beside it")
    func heldWords() {
      let title = HeaderTitle(header: PreviewStates.headerOnStage, dropsState: true)
      let whole = Self.width(title)
      var drawn: CGFloat = 0
      let held = HeldWordsLayout(hold: 60) {
        title.onGeometryChange(for: CGFloat.self) {
          $0.size.width
        } action: {
          drawn = $0
        }
      }
      #expect(Self.width(held, in: whole + 59) == whole)
      let host = NSHostingView(rootView: held)
      host.frame = CGRect(x: 0, y: 0, width: whole + 59, height: WindowChrome.titleBand)
      host.layoutSubtreeIfNeeded()
      #expect(drawn == Self.width(title, in: whole - 1))
    }
  }
#endif
