#if os(iOS)
  import EchoUI
  import SwiftUI
  import UIKit

  /// The control ring, drawn by the stage round what it shows of the picture, so it follows a zoom as the fingers move
  /// it without the window laying anything out: the accent on the inside of its edge, at the picture's corner. As
  /// control starts its edge closes in onto the picture from a little outside and settles with a little give, as it
  /// comes in; as control stops it opens out again as it goes; both on the spring the bar and the card under the
  /// picture switch on (``Motion/modeChange``), which a switch back halfway turns round from where it stands. With
  /// Reduce Motion it only fades. It never takes a touch.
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

    /// Stands the ring round what shows of the picture: by its size and centre, so the edge's move stays a transform
    /// over the frame.
    ///
    /// - Parameter frame: What shows of the picture, on the stage.
    func place(_ frame: CGRect) {
      bounds = CGRect(origin: .zero, size: frame.size)
      center = CGPoint(x: frame.midX, y: frame.midY)
    }

    /// Shows the ring while the person controls the Mac, or hides it: in `animate` where the switch is published in a
    /// transaction of its own, so it moves and turns back with the card and the bar, and otherwise on the mode's own
    /// spring.
    ///
    /// - Parameters:
    ///   - shown: Whether it shows.
    ///   - reduceMotion: Whether the person asked for less motion.
    ///   - animate: Runs its change in the switch's transaction; nil for the ring's own spring.
    func show(_ shown: Bool, reduceMotion: Bool, in animate: ((() -> Void) -> Void)? = nil) {
      let target: CGFloat = shown ? 1 : .zero
      guard alpha != target else {
        return
      }
      if reduceMotion {
        transform = .identity
        UIView.animate(withDuration: Motion.reducedDuration, delay: .zero, options: .curveEaseOut) {
          self.alpha = target
        }
        return
      }
      // From where it is drawn now, so one coming back while it still goes carries on from there.
      let drawn = layer.presentation() ?? layer
      if shown, drawn.opacity == .zero {
        transform = opened
      }
      let change = {
        self.alpha = target
        self.transform = shown ? .identity : self.opened
      }
      if let animate {
        animate(change)
      } else {
        UIView.animate(Motion.modeChange, changes: change)
      }
    }

    override func tintColorDidChange() {
      super.tintColorDidChange()
      layer.borderColor = tintColor.resolvedColor(with: traitCollection).cgColor
    }

    // The edge as far out from the picture as it starts coming in and ends going out.
    private var opened: CGAffineTransform {
      guard bounds.width > .zero, bounds.height > .zero else {
        return .identity
      }
      let reach = ViewerLayout.ringReach * 2
      return CGAffineTransform(
        scaleX: (bounds.width + reach) / bounds.width,
        y: (bounds.height + reach) / bounds.height
      )
    }
  }
#endif
