#if os(iOS)
  import UIKit
  import UIKit.UIGestureRecognizerSubclass

  /// Leaves iOS's swipe back to the window's left edge while a finger on the page is the Mac's or pans the picture. iOS
  /// takes that swipe from anywhere on a page, so as a finger it holds lands, this begins at once, which keeps the
  /// swipe back from beginning and touches nothing else, until every finger has lifted. It sits on the window, so the
  /// keys row and the bar count too, and it is asked as each finger lands, so it leaves no swipe switched off behind
  /// another page. A trackpad's scroll never reaches it: over the picture that is the stage's own, and beside it iOS's.
  final class SwipeBackGuard: UIGestureRecognizer {
    private let holds: (UITouch) -> Bool

    /// Creates the guard.
    ///
    /// - Parameter holds: Whether a finger that lands never swipes back, asked as it lands.
    init(holds: @escaping (UITouch) -> Bool) {
      self.holds = holds
      super.init(target: nil, action: nil)
      cancelsTouchesInView = false
      delaysTouchesEnded = false
    }

    /// The finger down never swipes back, as what it does on the Mac has begun.
    func hold() {
      if state == .possible, numberOfTouches > 0 {
        state = .began
      }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
      if state == .possible, touches.contains(where: holds) {
        state = .began
      }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
      end(.ended, with: event)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
      end(.cancelled, with: event)
    }

    override func canPrevent(_ preventedGestureRecognizer: UIGestureRecognizer) -> Bool {
      preventedGestureRecognizer.swipesBack
    }

    override func canBePrevented(by preventingGestureRecognizer: UIGestureRecognizer) -> Bool {
      false
    }

    // Over once no finger is down: one that stays after another lifted still never swipes back.
    private func end(_ over: UIGestureRecognizer.State, with event: UIEvent) {
      let touches = event.touches(for: self) ?? []
      if touches.allSatisfy({ [.ended, .cancelled].contains($0.phase) }) {
        state = state == .possible ? .failed : over
      }
    }
  }
#endif
