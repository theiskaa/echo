#if os(iOS)
  import SwiftUI

  /// ⌘'s slide in a middle of the keys row that scrolls: a long press beside the key's button that begins as the key's
  /// hold lasts, then tells where the finger is as it moves, in the row's room, and how its touch ended. It lets the
  /// scroll take the finger as any key there does, and stays on the finger past the button's edge, where the button
  /// lets go of it.
  struct KeyRowSlide: UIGestureRecognizerRepresentable {
    /// How long the finger stays before it begins.
    let hold: Duration
    /// The finger moved: where it is, in the row's room.
    let moved: (CGPoint) -> Void
    /// The touch ended: whether the finger lifted, rather than the system taking it.
    let ended: (Bool) -> Void

    func makeUIGestureRecognizer(context: Context) -> UILongPressGestureRecognizer {
      let press = UILongPressGestureRecognizer()
      press.minimumPressDuration = hold / .seconds(1)
      press.cancelsTouchesInView = false
      press.delegate = context.coordinator
      return press
    }

    func handleUIGestureRecognizerAction(_ recognizer: UILongPressGestureRecognizer, context: Context) {
      switch recognizer.state {
      case .began, .changed:
        moved(context.converter.location(in: KeyRowLayout.rowSpace))
      case .ended:
        ended(true)
      case .cancelled, .failed:
        ended(false)
      case .possible:
        break
      @unknown default:
        break
      }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator {
      Coordinator()
    }

    /// Lets the slide go on beside the scroll and the key's button.
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
      func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
      ) -> Bool {
        true
      }
    }
  }
#endif
