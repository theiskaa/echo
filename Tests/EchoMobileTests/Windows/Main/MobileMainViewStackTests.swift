#if os(iOS)
  import EchoTestClock
  import SwiftUI
  import Testing
  import UIKit

  @testable import EchoMobile
  @testable import EchoUI

  @MainActor
  @Suite(.timeLimit(.minutes(1)))
  struct MobileMainViewStackTests {
    // Half of the 1,008 KB iOS gives an app's main thread, in KB. A simulator's has 8 MB, so nothing stops here.
    // Measured on iOS 27.2, on an iPad and an iPhone alike: drawing took 428 in this debug build, and 353 in an
    // optimised one; with the picture's room no longer ``Apart``, 605 and 506; with no part apart, 1,101 and 982, near
    // the 938 with which a device stopped.
    private let most = 504
    // More layouts than the window takes to settle, as what it measures of itself is drawn in the next.
    private let passes = 20

    @Test("the fullest window leaves half of the main thread's stack free")
    func leavesHalfFree() async throws {
      let (controller, stage, _, close) = try await MobileController.controllingStudio(clock: ManualClock())
      defer { close() }
      controller.send(.main(.toggleFullScreen))
      stage.pane.input.line = true
      stage.pane.input.type("git push")
      let line = try #require(controller.state.strip)
      controller.send(.openPalette)
      var state = controller.state
      let worked = StackDepth.of { state = controller.state } / 1024
      try #require(state.keys != nil && state.fullScreen != nil && state.palette != nil)
      // Actions puts the line away, whose place in the window is drawn here all the same.
      state.strip = line
      let fullScreen = try depth(drawing: state)
      // The page goes deeper than full screen where a part of it is drawn inside another.
      state.fullScreen = nil
      let page = try depth(drawing: state)
      #expect(worked < most, "working out the window's state took \(worked) KB")
      #expect(fullScreen < most, "drawing the window in full screen took \(fullScreen) KB")
      #expect(page < most, "drawing the window took \(page) KB")
    }

    private func depth(drawing state: MobileMainState) throws -> Int {
      try UIWindow.test { window in
        defer { window.isHidden = true }
        return StackDepth.of { draw(state, in: window) } / 1024
      }
    }

    private func draw(_ state: MobileMainState, in window: UIWindow) {
      let view = MobileMainView(state: state) { _ in
      } picture: {
        Color.black
      } recorder: {
        EmptyView()
      } camera: {
        EmptyView()
      } live: {
        EmptyView()
      }
      window.rootViewController = UIHostingController(rootView: view.environment(\.windowFillsScreen, true))
      window.isHidden = false
      for _ in 0..<passes {
        window.layoutIfNeeded()
      }
    }
  }
#endif
