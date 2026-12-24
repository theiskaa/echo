#if os(macOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct MainViewIntroductionTests {
    // What the splash's disc lands on in a window drawn once.
    private func landing(on state: MainState, in room: CGSize) -> SplashLanding.Kind? {
      let landings = SplashLandings()
      let view = MainView(state: state) { _ in
      } picture: {
        EmptyView()
      }
      let host = NSHostingView(rootView: view.environment(\.splashLandings, landings))
      host.frame = CGRect(origin: .zero, size: room)
      host.layoutSubtreeIfNeeded()
      landings.open(in: host.bounds)
      return landings.landing?.kind
    }

    @Test("the splash never lands on a Mac's dot under the introduction, even where its page has no mark to land on")
    func nothingUnderIt() {
      var state = PreviewStates.mainHome
      #expect(landing(on: state, in: PreviewStates.mainSize) == .live)
      (state.stage, state.introduction) = (.reading, PreviewStates.macUse)
      #expect(landing(on: state, in: PreviewStates.mainSize) == .label)
      #expect(landing(on: state, in: MainLayout.leastSize) == nil)
    }

    @Test("what is under the introduction is told so, and nothing there goes on moving unseen")
    func tellsWhatIsUnderIt() {
      var state = PreviewStates.mainOnStage
      var told: [Bool] = []
      for introduction in [nil, PreviewStates.macUse] {
        state.introduction = introduction
        let view = MainView(state: state) { _ in
        } picture: {
          EnvironmentReader(\.isUnderIntroduction) { told.append($0) }
        }
        let host = NSHostingView(rootView: view)
        host.frame = CGRect(origin: .zero, size: PreviewStates.mainSize)
        host.layoutSubtreeIfNeeded()
      }
      #expect(told.first == false)
      #expect(told.last == true)
    }

    @Test("only Finish setting up's page is drawn as it comes, and a page is drawn back unless another Mac opens")
    func drawsPage() {
      var state = PreviewStates.mainNoMacs
      #expect(state.drawsIntroduction)
      state.introduction = PreviewStates.macUse
      #expect(state.drawsIntroduction)
      state.introduction = PreviewStates.macWelcome
      #expect(!state.drawsIntroduction)
      #expect(!PreviewStates.mainOnStage.drawsIntroduction)
      #expect(!PreviewStates.mainConnecting.drawsIntroduction)
    }
  }
#endif
