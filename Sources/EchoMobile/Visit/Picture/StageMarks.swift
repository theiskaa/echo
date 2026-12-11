#if os(iOS)
  import EchoUI
  import EchoWire
  import UIKit

  /// What the stage draws over the picture for fingers: the pointer Trackpad mode moves, in the Mac's pointer's shape;
  /// the system's magnifier over a hold; a tap's ring, growing as it fades; and a hold's ring, filling over the wait
  /// before the hold presses, then fading. With less motion asked for, the rings only fade, a hold's shown filled.
  @MainActor
  final class StageMarks {
    /// Whether the person asked for less motion.
    var reduceMotion = false
    // The pointer Trackpad mode draws, in the picture's own view.
    private let pointer = CALayer()
    private var shape: PointerShape?
    private var loupe: UITextLoupeSession?
    private var holdRing: CAShapeLayer?
    // The stage, which the rings and the magnifier go over.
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
    ///
    /// - Parameter shape: The shape.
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
      guard let ring = circle(at: point) else {
        return
      }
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
      play(motion, on: ring, for: Motion.ring)
    }

    /// A hold's ring where a finger landed, filling over the wait before the hold presses, then fading as the hold
    /// takes over; with less motion, shown filled and only fading.
    ///
    /// - Parameter point: Where, on the stage.
    func beginHoldRing(at point: CGPoint) {
      endHoldRing()
      guard let ring = circle(at: point) else {
        return
      }
      holdRing = ring
      let wait = StageGesture.holdTime / .seconds(1)
      let fill = CABasicAnimation(keyPath: "strokeEnd")
      fill.fromValue = reduceMotion ? 1 : 0
      fill.toValue = 1
      fill.duration = wait
      let fade = CABasicAnimation(keyPath: "opacity")
      fade.fromValue = 1
      fade.toValue = 0
      fade.beginTime = wait
      fade.duration = Motion.ring
      // Shown whole while it fills, before its fade begins.
      fade.fillMode = .backwards
      play([fill, fade], on: ring, for: wait + Motion.ring)
    }

    /// A hold's ring goes at once: the finger lifted, moved or was joined before the hold pressed.
    func endHoldRing() {
      holdRing?.removeFromSuperlayer()
      holdRing = nil
    }

    // A ring's circle at `point` of the stage, in the accent, transparent until it plays.
    private func circle(at point: CGPoint) -> CAShapeLayer? {
      guard let stage else {
        return nil
      }
      let ring = CAShapeLayer()
      // From the top, clockwise, so a hold's ring fills as a clock's hand goes.
      let circle = UIBezierPath(
        arcCenter: .zero,
        radius: TouchLayout.ring / 2,
        startAngle: -.pi / 2,
        endAngle: .pi * 2 - .pi / 2,
        clockwise: true
      )
      ring.path = circle.cgPath
      ring.fillColor = nil
      ring.strokeColor = stage.tintColor.cgColor
      ring.lineWidth = TouchLayout.ringLine
      ring.position = point
      ring.opacity = .zero
      stage.layer.addSublayer(ring)
      return ring
    }

    // Plays `motion` on `ring` over `duration` seconds, easing out, and takes the ring away once played.
    private func play(_ motion: [CAAnimation], on ring: CAShapeLayer, for duration: CFTimeInterval) {
      let played = CAAnimationGroup()
      played.animations = motion
      played.duration = duration
      played.timingFunction = CAMediaTimingFunction(name: .easeOut)
      CATransaction.begin()
      CATransaction.setCompletionBlock { ring.removeFromSuperlayer() }
      ring.add(played, forKey: nil)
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
