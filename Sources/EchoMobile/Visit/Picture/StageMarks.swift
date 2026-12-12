#if os(iOS)
  import EchoUI
  import EchoWire
  import UIKit

  /// What the stage draws over the picture for fingers: the pointer Trackpad mode moves, in the Mac's pointer's shape;
  /// the system's magnifier over a hold; a tap's ring, growing as it fades, which with less motion asked for only
  /// fades; and on the trackpad a soft light under each finger, which fades as it lifts.
  @MainActor
  final class StageMarks {
    /// Whether the person asked for less motion.
    var reduceMotion = false
    // The pointer Trackpad mode draws, in the picture's own view.
    private let pointer = CALayer()
    private var shape: PointerShape?
    private var loupe: UITextLoupeSession?
    // A light's middle, where its gradient starts, of its size.
    private static let middle = CGPoint(x: 0.5, y: 0.5)
    // The light under each finger on the trackpad, by its touch.
    private var lights: [ObjectIdentifier: CAGradientLayer] = [:]
    // The stage, which the ring and the magnifier go over.
    private weak var stage: UIView?

    /// Marks over `stage`, the drawn pointer in `canvas`, the picture's own view, hidden.
    ///
    /// - Parameters:
    ///   - stage: The stage.
    ///   - canvas: The picture's own view.
    init(over stage: UIView, canvas: UIView) {
      self.stage = stage
      pointer.isHidden = true
      pointer.shadowColor = UIColor(Palette.cursorEdge).cgColor
      pointer.shadowOpacity = 1
      pointer.shadowRadius = TouchLayout.cursorEdge
      pointer.shadowOffset = .zero
      canvas.layer.addSublayer(pointer)
      look(.arrow)
    }

    /// Whether the drawn pointer shows.
    var showsPointer: Bool {
      !pointer.isHidden
    }

    /// The drawn pointer takes the Mac's pointer's shape, its hot spot staying where it is.
    func look(_ shape: PointerShape) {
      guard shape != self.shape else {
        return
      }
      let look = CursorLook.look(shape)
      let configuration = UIImage.SymbolConfiguration(pointSize: TouchLayout.cursor)
      guard
        let symbol = UIImage(systemName: look.symbol, withConfiguration: configuration)?
          .withTintColor(UIColor(Palette.cursorInk), renderingMode: .alwaysOriginal)
      else {
        return
      }
      self.shape = shape
      let image = UIGraphicsImageRenderer(size: symbol.size)
        .image { _ in symbol.draw(at: .zero) }
      at {
        pointer.contents = image.cgImage
        pointer.contentsScale = image.scale
        pointer.bounds = CGRect(origin: .zero, size: symbol.size)
        pointer.anchorPoint = look.hotSpot
      }
    }

    /// The drawn pointer shows at `point` of the picture, or hides.
    ///
    /// - Parameter point: Where its hot spot is, in the picture's own points; nil to hide it.
    func showPointer(at point: CGPoint?) {
      at {
        if let point {
          pointer.position = point
        }
        pointer.isHidden = point == nil
      }
    }

    /// The drawn pointer keeps its size while the picture's view is scaled by `scale`, as a pinch scales it.
    ///
    /// - Parameter scale: How far the picture's view is scaled; 1 for none.
    func keepSize(under scale: CGFloat) {
      at {
        pointer.setAffineTransform(CGAffineTransform(scaleX: 1 / scale, y: 1 / scale))
      }
    }

    /// The system's magnifier shows over a hold that pressed where the finger is, so the end of a drag is aimed at the
    /// Mac's pixels under it.
    ///
    /// - Parameter point: Where the finger is, in the stage's points.
    func showLoupe(at point: CGPoint) {
      if let stage {
        loupe = UITextLoupeSession.begin(at: point, fromSelectionWidgetView: nil, in: stage)
      }
    }

    /// The magnifier follows the holding finger, while it shows.
    ///
    /// - Parameter point: Where the finger is, in the stage's points.
    func moveLoupe(to point: CGPoint) {
      loupe?.move(to: point, withCaretRect: CGRect(origin: point, size: .zero), trackingCaret: false)
    }

    /// The magnifier goes, as the hold lifted or everything was let go.
    func hideLoupe() {
      loupe?.invalidate()
      loupe = nil
    }

    /// A tap's ring where it landed, in the accent, growing from a little smaller as it fades, then gone; with less
    /// motion, it only fades.
    ///
    /// - Parameter point: Where, on the stage.
    func ring(at point: CGPoint) {
      guard let stage else {
        return
      }
      let ring = CAShapeLayer()
      let radius = TouchLayout.ring / 2
      ring.path = UIBezierPath(ovalIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2)).cgPath
      ring.fillColor = nil
      ring.strokeColor = stage.tintColor.cgColor
      ring.lineWidth = TouchLayout.ringLine
      ring.position = point
      ring.opacity = .zero
      stage.layer.addSublayer(ring)
      let fade = CABasicAnimation(keyPath: "opacity")
      fade.fromValue = 1
      fade.toValue = 0
      var motion: [CAAnimation] = [fade]
      if !reduceMotion {
        let grow = CABasicAnimation(keyPath: "transform.scale")
        grow.fromValue = TouchLayout.ringFrom
        grow.toValue = 1
        motion.append(grow)
      }
      let played = CAAnimationGroup()
      played.animations = motion
      played.duration = Motion.ring
      played.timingFunction = CAMediaTimingFunction(name: .easeOut)
      CATransaction.begin()
      CATransaction.setCompletionBlock { ring.removeFromSuperlayer() }
      ring.add(played, forKey: nil)
      CATransaction.commit()
    }

    /// The trackpad's lights follow the fingers on it: a finger that landed gets one, one that moved takes it along,
    /// and one that lifted leaves its light to fade.
    ///
    /// - Parameters:
    ///   - fingers: Where each finger down on the trackpad is, on the stage, by its touch; none off the trackpad.
    ///   - dragging: Whether a finger drags, which lights them in the accent.
    func light(_ fingers: [ObjectIdentifier: CGPoint], dragging: Bool) {
      guard let stage, !fingers.isEmpty || !lights.isEmpty else {
        return
      }
      for (finger, light) in lights where fingers[finger] == nil {
        lights[finger] = nil
        fade(light)
      }
      guard !fingers.isEmpty else {
        return
      }
      let dark = stage.traitCollection.userInterfaceStyle == .dark
      let ink: UIColor = dragging ? stage.tintColor : UIColor(Palette.contact)
      let middle = ink.withAlphaComponent(dark ? Palette.contactDark : Palette.contactLight)
      at {
        for (finger, point) in fingers {
          let light = lights[finger] ?? newLight(in: stage)
          lights[finger] = light
          light.colors = [middle.cgColor, middle.withAlphaComponent(.zero).cgColor]
          light.position = point
        }
      }
    }

    // A finger's light, round and soft to its edge.
    private func newLight(in stage: UIView) -> CAGradientLayer {
      let light = CAGradientLayer()
      light.type = .radial
      light.startPoint = Self.middle
      light.endPoint = CGPoint(x: 1, y: 1)
      light.bounds = CGRect(origin: .zero, size: CGSize(width: TouchLayout.contact, height: TouchLayout.contact))
      stage.layer.addSublayer(light)
      return light
    }

    // A lifted finger's light fades, then goes.
    private func fade(_ light: CALayer) {
      let fade = CABasicAnimation(keyPath: "opacity")
      fade.fromValue = light.opacity
      fade.toValue = 0
      fade.duration = TouchLayout.contactOut
      fade.timingFunction = CAMediaTimingFunction(name: .easeOut)
      CATransaction.begin()
      CATransaction.setCompletionBlock { light.removeFromSuperlayer() }
      light.opacity = .zero
      light.add(fade, forKey: nil)
      CATransaction.commit()
    }

    // Changes to the drawn pointer take effect at once, without the implicit animation a sublayer's changes get.
    private func at(_ change: () -> Void) {
      CATransaction.begin()
      CATransaction.setDisableActions(true)
      change()
      CATransaction.commit()
    }
  }
#endif
