#if os(iOS)
  import EchoUI
  import UIKit

  /// The control ring, drawn by the stage round what it shows of the picture, so it follows a zoom as the fingers move
  /// it without the window laying anything out: the accent on the inside of its edge, at the picture's corner. It comes
  /// in softly as control starts and goes out quicker as it stops, or only fades with Reduce Motion, and never takes a
  /// touch.
  final class StageRing: UIView {
    /// Creates the ring, hidden.
    init() {
      super.init(frame: .zero)
      isUserInteractionEnabled = false
      alpha = .zero
      layer.borderWidth = ViewerLayout.ring
      layer.cornerRadius = MainLayout.screenRadius
      layer.cornerCurve = .continuous
      registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (ring: StageRing, _) in
        ring.tintColorDidChange()
      }
      tintColorDidChange()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
      nil
    }

    /// Shows the ring while the person controls the Mac, or hides it.
    ///
    /// - Parameters:
    ///   - shown: Whether it shows.
    ///   - reduceMotion: Whether the person asked for less motion.
    func show(_ shown: Bool, reduceMotion: Bool) {
      let target: CGFloat = shown ? 1 : .zero
      guard alpha != target else {
        return
      }
      if reduceMotion {
        UIView.animate(withDuration: Motion.reducedDuration, delay: .zero, options: .curveEaseOut) {
          self.alpha = target
        }
      } else if shown {
        UIView.animate(springDuration: Motion.modeChangeDuration, bounce: .zero) {
          self.alpha = target
        }
      } else {
        UIView.animate(withDuration: Motion.ringOutDuration, delay: .zero, options: .curveEaseOut) {
          self.alpha = target
        }
      }
    }

    override func tintColorDidChange() {
      super.tintColorDidChange()
      layer.borderColor = tintColor.resolvedColor(with: traitCollection).cgColor
    }
  }
#endif
