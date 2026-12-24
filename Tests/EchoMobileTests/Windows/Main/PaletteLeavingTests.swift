#if os(iOS)
  import EchoTestSupport
  import Observation
  import SwiftUI
  import Testing
  import UIKit

  @testable import EchoUI

  @MainActor
  @Suite(.timeLimit(.minutes(1)))
  struct PaletteLeavingTests {
    // The window as it draws, and what Actions said of itself.
    @Observable
    @MainActor
    final class Shown {
      var state = PreviewStates.mobileWatching
      var appeared = false
      var gone = false

      func take(_ event: MobileEvent) {
        switch event {
        case .palette(.appeared):
          appeared = true
        case .palette(.dismissed):
          gone = true
        default:
          break
        }
      }
    }

    private struct Window: View {
      let shown: Shown

      var body: some View {
        MobileMainView(state: shown.state, send: shown.take) {
          Color.black
        } recorder: {
          EmptyView()
        } camera: {
          EmptyView()
        } live: {
          EmptyView()
        }
      }
    }

    @Test("Actions closed over a picture says it has gone by itself, with the list of Macs off screen behind it")
    func saysItHasGone() async throws {
      let window = try UIWindow.test { $0 }
      let shown = Shown()
      let host = UIHostingController(rootView: Window(shown: shown))
      host.traitOverrides.horizontalSizeClass = .compact
      window.rootViewController = host
      window.isHidden = false
      defer { window.isHidden = true }
      window.layoutIfNeeded()
      shown.state.palette = PreviewStates.paletteWatching
      await untilObserved { shown.appeared }
      shown.state.palette = nil
      await untilObserved { shown.gone }
    }
  }
#endif
