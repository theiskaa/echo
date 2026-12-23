#if os(macOS)
  import AppKit
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct PanelOpeningTests {
    @Test("a panel opening after sharing changed while it was closed shows its switch as it is, with nothing moving")
    func openingShowsTheSwitchAsItIs() {
      var shared = PreviewStates.panelInUse
      shared.isSharing = true
      var stopped = shared
      stopped.isSharing = false
      let hosting = NSHostingView(rootView: PanelView(state: shared, opening: 1, isOpen: true) { _ in })
      let window = window(of: hosting)
      _ = frames(of: hosting, for: 0.4)
      // The next opening, as the menu bar draws and measures it before it shows.
      hosting.rootView = PanelView(state: stopped, opening: 2, isOpen: true) { _ in }
      _ = hosting.fittingSize
      let drawn = frames(of: hosting, for: 0.35)
      #expect(drawn.count >= 2)
      let last = drawn.last
      #expect(drawn.allSatisfy { $0 == last })
      window.close()
    }

    @Test(
      "a panel put away while a look is under way holds its mark still, where an open one's swaps",
      .enabled(if: !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion)
    )
    func puttingAwayStopsTheMark() {
      let state = PreviewStates.panelLooking
      let hosting = NSHostingView(rootView: PanelView(state: state, opening: 1, isOpen: true) { _ in })
      let window = window(of: hosting)
      // Longer than the mark rests at each end, so one that swaps is seen to.
      let seconds = Motion.markHold * 1.5
      #expect(Set(frames(of: hosting, for: seconds)).count > 1)
      hosting.rootView = PanelView(state: state, opening: 1, isOpen: false) { _ in }
      _ = hosting.fittingSize
      let drawn = frames(of: hosting, for: seconds)
      #expect(drawn.count > 1)
      #expect(Set(drawn).count == 1)
      window.close()
    }

    // Never shown: SwiftUI and AppKit still move what they draw in it.
    private func window(of view: NSView) -> NSWindow {
      let window = NSWindow(
        contentRect: NSRect(x: 0, y: 0, width: PanelLayout.width, height: 600),
        styleMask: [.borderless],
        backing: .buffered,
        defer: false
      )
      window.isReleasedWhenClosed = false
      window.contentView = view
      return window
    }

    // The view's pixels every few milliseconds for `seconds`.
    private func frames(of view: NSView, for seconds: Double) -> [Data] {
      let end = Date(timeIntervalSinceNow: seconds)
      var frames: [Data] = []
      while Date() < end {
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.01))
        guard let picture = view.bitmapImageRepForCachingDisplay(in: view.bounds) else {
          continue
        }
        view.cacheDisplay(in: view.bounds, to: picture)
        if let data = picture.bitmapData {
          frames.append(Data(bytes: data, count: picture.bytesPerRow * picture.pixelsHigh))
        }
      }
      return frames
    }
  }
#endif
