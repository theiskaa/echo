#if os(iOS)
  import EchoUI
  import SwiftUI
  import UIKit

  /// ⌘'s slide in a middle of the keys row that scrolls, over the whole window (``KeyRowSlideFeed``): a long press that
  /// takes only a finger landing on the key, and begins once it has stayed for the key's hold from its landing,
  /// wherever it went meanwhile, as the row judges a still hold from where it landed. Then it tells where the finger is
  /// as it moves and where it lifts, in the window. It lets the scroll and the key's button have the finger too, so the
  /// scroll can take it as any key's there, and stays on it past the button's edge.
  struct KeyRowSlide: UIGestureRecognizerRepresentable {
    /// Where it meets the key.
    let feed: KeyRowSlideFeed

    func makeUIGestureRecognizer(context: Context) -> UILongPressGestureRecognizer {
      let press = UILongPressGestureRecognizer()
      press.minimumPressDuration = KeyRowLayout.hold / .seconds(1)
      press.allowableMovement = .greatestFiniteMagnitude
      press.cancelsTouchesInView = false
      press.delaysTouchesEnded = false
      press.delegate = context.coordinator
      return press
    }

    func handleUIGestureRecognizerAction(_ recognizer: UILongPressGestureRecognizer, context: Context) {
      // The window by name: with none, UIKit answers in the upright screen's points however the phone is held.
      let now = recognizer.location(in: recognizer.view?.window)
      switch recognizer.state {
      case .began:
        feed.tell(.held(landing: context.coordinator.landing ?? now, now: now))
      case .changed:
        feed.tell(.moved(now))
      case .ended:
        feed.tell(.lifted(now))
      case .cancelled, .failed:
        feed.tell(.taken)
      case .possible:
        break
      @unknown default:
        break
      }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator {
      Coordinator(feed: feed)
    }

    /// Takes only a finger landing on the key, noting where, and lets the slide go on beside the scroll and the key's
    /// button.
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
      /// Where the finger it took landed, in the window.
      private(set) var landing: CGPoint?
      private let feed: KeyRowSlideFeed

      init(feed: KeyRowSlideFeed) {
        self.feed = feed
      }

      func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        let point = touch.location(in: nil)
        guard feed.lands(at: point) else {
          return false
        }
        landing = point
        return true
      }

      func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
      ) -> Bool {
        true
      }
    }
  }
#endif
