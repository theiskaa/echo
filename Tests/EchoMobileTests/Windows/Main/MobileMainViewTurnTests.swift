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
    // The room Echo's own keyboard takes from the foot of a phone held sideways.
    private let keyboardUp: CGFloat = 200
    // How many passes of the run loop the window is given to settle, each running only what is due, never waiting.
    private let passes = 20

    @Test("a visit beside the rail keeps its page the window's size while a keyboard going down still takes its foot")
    func sidewaysPageKeepsTheWindowsSize() throws {
      let rooms = Recorder<PictureRoom>()
      let sample = try #require(PreviewStates.mobileMains.first { $0.name == "keys" })
      try UIWindow.test { window in
        let view = page(sample.state) { event in
          if case .pictureRoom(let room) = event {
            rooms.record(room)
          }
        }
        let host = UIHostingController(rootView: view)
        host.additionalSafeAreaInsets.bottom = keyboardLeft
        show(host, in: window)
        layOut(window)
        window.isHidden = true
      }
      let beside = rooms.all.filter { $0.rail != nil }
      #expect(!beside.isEmpty)
      #expect(beside.allSatisfy { $0.whole.height <= sideways.height })
      #expect(rooms.all.count < passes)
    }

    @Test("a finger finds the rail's keys as Echo's keyboard goes, and none of the row's still on their way out")
    func fingerFindsTheRailsKeys() throws {
      let feed = KeyRowPressFeed()
      let sample = try #require(PreviewStates.mobileMains.first { $0.name == "keys" })
      try UIWindow.test { window in
        let host = UIHostingController(rootView: page(sample.state, feed: feed, keyboard: keyboardUp))
        show(host, in: window)
        layOut(window)
        let row = columns(feed)
        host.rootView = page(sample.state, feed: feed)
        layOut(window)
        let rail = columns(feed)
        #expect(!row.isEmpty)
        #expect(!rail.isEmpty)
        #expect(rail.isDisjoint(with: row))
        window.isHidden = true
      }
    }

    // Where across the window a finger finds a key, at whatever height, as the row's keys go straight down.
    private func columns(_ feed: KeyRowPressFeed) -> Set<CGFloat> {
      let step = KeyRowLayout.key / 2
      let across = stride(from: 0, to: sideways.width, by: step)
      let down = stride(from: 0, to: sideways.height, by: step)
      return Set(across.filter { x in down.contains { y in feed.takes(CGPoint(x: x, y: y)) } })
    }

    private func page(
      _ state: MobileMainState,
      feed: KeyRowPressFeed? = nil,
      keyboard: CGFloat = 0,
      send: @escaping (MobileEvent) -> Void = { _ in }
    ) -> some View {
      MobileMainView(state: state, send: send) {
        Color.black
      } recorder: {
        EmptyView()
      } camera: {
        EmptyView()
      } live: {
        EmptyView()
      }
      .environment(\.windowFillsScreen, true)
      .environment(\.keyRowPressFeed, feed)
      .environment(\.keyboardRoom, keyboard)
      // As the app's scene moves it, so the keys that leave stand on for a while.
      .animation(Motion.slide, value: keyboard)
    }

    private func show(_ host: UIViewController, in window: UIWindow) {
      window.frame = sideways
      host.traitOverrides.horizontalSizeClass = .compact
      window.rootViewController = host
      window.isHidden = false
    }

    private func layOut(_ window: UIWindow) {
      for _ in 0..<passes {
        window.layoutIfNeeded()
        RunLoop.main.run(mode: .default, before: .distantPast)
      }
    }
  }
#endif
