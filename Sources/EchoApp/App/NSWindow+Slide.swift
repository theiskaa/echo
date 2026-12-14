import AppKit
import EchoUI
import QuartzCore

extension NSWindow {
  // The key a window's frame animates under, for its animator.
  private static let frameKey = "frame"

  /// Moves the window to `target` on the sidebar's spring (``Motion/slideSpring``), so the window's edges travel with
  /// the sidebar's; under Reduce Motion it is there at once, as the sidebar is. A move that comes mid-way takes over
  /// from where the window is. Either way `done` comes after this call returns, as the move ends.
  ///
  /// - Parameters:
  ///   - target: The frame it goes to.
  ///   - done: Called once it is there, or once a newer move has taken over.
  func slide(to target: CGRect, then done: @escaping @MainActor () -> Void) {
    let spring = CASpringAnimation.slide
    let still = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    let kept = animations
    if !still {
      animations[Self.frameKey] = spring
    }
    NSAnimationContext.runAnimationGroup { context in
      context.duration = still ? 0 : spring.duration
      let animator = animator()
      animator.setFrame(target, display: true)
    } completionHandler: {
      MainActor.assumeIsolated {
        done()
      }
    }
    // The animator took the spring as the move set off; the window's other moves keep their own curves.
    animations = kept
  }
}
