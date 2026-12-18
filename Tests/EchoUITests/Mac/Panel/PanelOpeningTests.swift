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
      let hosting = NSHostingView(rootView: PanelView(state: shared, opening: 1) { _ in })
      let size = CGSize(width: PanelLayout.width, height: 600)
      // Never shown: SwiftUI and AppKit still move what they draw in it.
      let window = NSWindow(
        contentRect: NSRect(origin: .zero, size: size),
        styleMask: [.borderless],
        backing: .buffered,
        defer: false
      )
      window.isReleasedWhenClosed = false
      window.contentView = hosting
      _ = frames(of: hosting, for: 0.4)
      // The next opening, as the menu bar draws and measures it before it shows.
      hosting.rootView = PanelView(state: stopped, opening: 2) { _ in }
      _ = hosting.fittingSize
      let drawn = frames(of: hosting, for: 0.35)
      #expect(drawn.count >= 2)
      let last = drawn.last
      #expect(drawn.allSatisfy { $0 == last })
      window.close()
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
