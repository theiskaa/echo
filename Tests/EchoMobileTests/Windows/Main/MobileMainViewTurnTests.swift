#if os(iOS)
  import EchoTestSupport
  import SwiftUI
  import Testing
  import UIKit

  @testable import EchoUI

  @MainActor
  struct MobileMainViewTurnTests {
    // A phone held sideways, which stands the picture beside the rail.
    private let sideways = CGRect(x: 0, y: 0, width: 874, height: 402)
    // The room a keyboard going down as the device turns still takes from the page's foot for a moment.
    private let keyboardLeft: CGFloat = 120
    // How many passes of the run loop the window is given to settle, each running only what is due, never waiting.
    private let passes = 20

    @Test("a visit beside the rail keeps its page the window's size while a keyboard going down still takes its foot")
    func sidewaysPageKeepsTheWindowsSize() throws {
      let rooms = Recorder<PictureRoom>()
      let sample = try #require(PreviewStates.mobileMains.first { $0.name == "keys" })
      try UIWindow.test { window in
        window.frame = sideways
        let view = MobileMainView(state: sample.state) { event in
          if case .pictureRoom(let room) = event {
            rooms.record(room)
          }
        } picture: {
          Color.black
        } recorder: {
          EmptyView()
        } camera: {
          EmptyView()
        } live: {
          EmptyView()
        }
        let host = UIHostingController(rootView: view.environment(\.windowFillsScreen, true))
        host.traitOverrides.horizontalSizeClass = .compact
        host.additionalSafeAreaInsets.bottom = keyboardLeft
        window.rootViewController = host
        window.isHidden = false
        for _ in 0..<passes {
          window.layoutIfNeeded()
          RunLoop.main.run(mode: .default, before: .distantPast)
        }
        window.isHidden = true
      }
      let beside = rooms.all.filter { $0.rail != nil }
      #expect(!beside.isEmpty)
      #expect(beside.allSatisfy { $0.whole.height <= sideways.height })
      #expect(rooms.all.count < passes)
    }
  }
#endif
