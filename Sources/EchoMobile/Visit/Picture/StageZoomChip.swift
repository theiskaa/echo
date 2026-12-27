#if os(iOS)
  import EchoUI
  import UIKit

  /// What the zoom hint and the zoom map share as the stage draws them: hidden at first, it comes in at once on a short
  /// fade and goes on a longer one, and a tap lands on it while it shows or fades, in its reach (``OverlayReach``). It
  /// is hidden from VoiceOver, as the stage's value says what it does and its actions go to Fit.
  class StageZoomChip: UIView {
    /// The person tapped it.
    var tapped: () -> Void = {}
    /// Whether it shows, or is on its way in.
    private(set) var shows = false

    /// Creates it, hidden.
    init() {
      super.init(frame: .zero)
      isUserInteractionEnabled = false
      accessibilityElementsHidden = true
      alpha = .zero
      layer.cornerCurve = .continuous
      addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tap)))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
      nil
    }

    /// Comes in, if it isn't in.
    ///
    /// - Parameter reduceMotion: Whether the person asked for less motion.
    final func comeIn(reduceMotion: Bool) {
      guard !shows else {
        return
      }
      shows = true
      isUserInteractionEnabled = true
      UIView.animate(
        withDuration: reduceMotion ? Motion.reducedDuration : Motion.cardIn,
        delay: .zero,
        options: [.allowUserInteraction, .beginFromCurrentState]
      ) {
        self.alpha = 1
      }
    }

    /// Goes, on a fade, through which a tap on it still lands on it.
    final func hide() {
      guard shows else {
        return
      }
      shows = false
      UIView.animate(
        withDuration: Motion.zoomHintOut,
        delay: .zero,
        options: [.curveEaseOut, .allowUserInteraction, .beginFromCurrentState]
      ) {
        self.alpha = .zero
      } completion: { _ in
        self.isUserInteractionEnabled = self.shows
      }
    }

    /// Whether a finger at `point` of the stage lands on it: in its reach (``OverlayReach``) while it shows or fades.
    ///
    /// - Parameter point: The point, on the stage.
    /// - Returns: Whether it does.
    final func reaches(_ point: CGPoint) -> Bool {
      let drawn = layer.presentation() ?? layer
      let reach = OverlayReach.frame(frame, in: superview?.bounds)
      return (shows || drawn.opacity > .zero) && reach.contains(point)
    }

    // Its own, as a view fading out is clear to UIKit's from the start of its fade, though it still shows.
    final override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
      isUserInteractionEnabled && self.point(inside: point, with: event) ? self : nil
    }

    final override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
      let room = superview.map { convert($0.bounds, from: $0) }
      let reach = OverlayReach.frame(bounds, in: room)
      return reach.contains(point)
    }

    @objc private func tap() {
      tapped()
    }
  }
#endif
