#if os(iOS)
  import EchoUI
  import EchoWire
  import UIKit

  /// The card that shows one of the glass's round corners whole while Trackpad mode's pointer is under it, in full
  /// screen (``GlassCorners``): the picture last drawn, a little larger, and the pointer on it. It takes no touch.
  final class StageCornerCard: UIView {
    // What the card cuts to its shape: the still of the picture and the pointer over it.
    private let face = UIView()
    private let pointer = CALayer()
    private let still: LiveStill?

    /// The part of the display the still is of, once one is made; nil for all of it.
    var part: Region?

    /// Whether it has no still of the picture yet.
    var isEmpty: Bool {
      still?.layer.contents == nil
    }

    /// Creates the card, hidden.
    ///
    /// - Parameter still: The still of the picture it shows, which it paces while it stands.
    init(still: LiveStill?) {
      self.still = still
      super.init(frame: .zero)
      isUserInteractionEnabled = false
      alpha = .zero
      layer.shadowColor = UIColor(CornerCardLook.shadow).cgColor
      layer.shadowOpacity = 1
      layer.shadowRadius = CornerCardLook.shadowRadius
      layer.shadowOffset = CGSize(width: .zero, height: CornerCardLook.shadowDrop)
      face.clipsToBounds = true
      face.layer.cornerRadius = CornerCardLook.corner
      face.layer.cornerCurve = .continuous
      face.layer.borderColor = UIColor(CornerCardLook.edge).cgColor
      face.layer.borderWidth = CornerCardLook.line
      if let still {
        face.layer.addSublayer(still.layer)
      }
      face.layer.addSublayer(pointer)
      addSubview(face)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
      nil
    }

    /// Shows a corner, or the same one again as the pointer moves in it.
    ///
    /// - Parameters:
    ///   - corner: The corner.
    ///   - glass: The glass's size.
    ///   - picture: Where the pictures drawn now stand on the glass.
    ///   - pixels: How many pixels those are.
    ///   - mark: The drawn pointer, which the card draws the same, and where its hot spot is on the glass.
    func show(
      _ corner: GlassCorners.Corner,
      glass: CGSize,
      picture: CGRect,
      pixels: CGSize,
      mark: (pointer: CALayer, at: CGPoint)
    ) {
      let card = GlassCorners.card(corner, glass: glass)
      let at = GlassCorners.inCard(CGRect(origin: mark.at, size: .zero), corner, glass: glass)
      CALayer.atOnce {
        frame = card
        face.frame = bounds
        layer.shadowPath =
          UIBezierPath(roundedRect: bounds, cornerRadius: CornerCardLook.corner)
          .cgPath
        still?.layer.frame = GlassCorners.inCard(picture, corner, glass: glass)
        pointer.contents = mark.pointer.contents
        pointer.contentsScale = mark.pointer.contentsScale
        pointer.bounds = mark.pointer.bounds
        pointer.anchorPoint = mark.pointer.anchorPoint
        pointer.position = at.origin
      }
      still?.fit(pixels)
      still?.want(.fresh(every: CornerCardLook.beat))
      fade(to: 1)
    }

    /// Goes, as the pointer left the corner or hid; its still goes with it.
    func hide() {
      guard alpha != .zero else {
        return
      }
      still?.want(.held)
      fade(to: .zero)
    }

    private func fade(to alpha: CGFloat) {
      guard self.alpha != alpha else {
        return
      }
      UIView.animate(withDuration: Motion.reducedDuration, delay: .zero, options: .beginFromCurrentState) {
        self.alpha = alpha
      } completion: { [weak self] _ in
        if let self, self.alpha == .zero {
          still?.want(.gone)
        }
      }
    }
  }
#endif
