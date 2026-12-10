#if os(iOS)
  import EchoUI
  import EchoWire
  import UIKit

  extension StageView {
    /// The pointer Trackpad mode draws: a layer over the picture, in the Mac's pointer's shape, its point where the
    /// Mac's pointer is, moved without animation as a finger moves it, so it never lags. It is the Mac's own pointer
    /// drawn here, as the Mac leaves its pointer out of the picture while it is controlled: black, with a light edge,
    /// at a size a person reads.
    func addCursor() {
      cursorLayer.isHidden = true
      cursorLayer.shadowColor = UIColor(Palette.cursorEdge).cgColor
      cursorLayer.shadowOpacity = 1
      cursorLayer.shadowRadius = TouchLayout.cursorEdge
      cursorLayer.shadowOffset = .zero
      canvas.layer.addSublayer(cursorLayer)
      lookCursor(.arrow)
    }

    /// Draws the pointer in the Mac's pointer's shape, its point at the shape's hot spot (``CursorLook``).
    ///
    /// - Parameter shape: The shape.
    func lookCursor(_ shape: PointerShape) {
      guard shape != cursorShape else {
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
      cursorShape = shape
      let image = UIGraphicsImageRenderer(size: symbol.size)
        .image { _ in symbol.draw(at: .zero) }
      CATransaction.begin()
      CATransaction.setDisableActions(true)
      cursorLayer.contents = image.cgImage
      cursorLayer.contentsScale = image.scale
      cursorLayer.bounds = CGRect(origin: .zero, size: symbol.size)
      cursorLayer.anchorPoint = look.hotSpot
      CATransaction.commit()
      drawCursor()
    }

    /// Shows the drawn pointer where the Mac's pointer is, or hides it.
    ///
    /// - Parameter shown: Whether it shows.
    func showCursor(_ shown: Bool) {
      guard cursorLayer.isHidden == shown else {
        return
      }
      CATransaction.begin()
      CATransaction.setDisableActions(true)
      cursorLayer.isHidden = !shown
      CATransaction.commit()
      drawCursor()
    }

    /// Moves the drawn pointer to where the Mac's pointer is now, at once.
    func drawCursor() {
      guard !cursorLayer.isHidden, let input = pane?.input else {
        return
      }
      CATransaction.begin()
      CATransaction.setDisableActions(true)
      cursorLayer.position = input.cursorPoint(in: canvas.bounds.size)
      CATransaction.commit()
    }

    /// The system's own magnifier over a hold, as the loupe's rule steps it: Echo draws nothing of its own, and where
    /// the system gives none, as over a picture it can't magnify, there is none.
    ///
    /// - Parameter step: What it does now; nothing for none.
    func showLoupe(_ step: LoupeTrigger.Step?) {
      switch step {
      case .show(let point):
        loupe = UITextLoupeSession.begin(at: point, fromSelectionWidgetView: nil, in: self)
      case .move(let point):
        loupe?.move(to: point, withCaretRect: CGRect(origin: point, size: .zero), trackingCaret: false)
      case .hide:
        loupe?.invalidate()
        loupe = nil
      case nil:
        break
      }
    }

    /// A ring where a tap landed, in the accent: it grows out from under the finger as it fades, or, with Reduce
    /// Motion, only fades. Gone once played.
    ///
    /// - Parameter point: Where it landed, on the stage.
    func ring(at point: CGPoint) {
      let ring = CAShapeLayer()
      let side = TouchLayout.ring
      let circle = UIBezierPath(ovalIn: CGRect(x: -side / 2, y: -side / 2, width: side, height: side))
      ring.path = circle.cgPath
      ring.fillColor = nil
      ring.strokeColor = tintColor.cgColor
      ring.lineWidth = TouchLayout.ringLine
      ring.position = point
      ring.opacity = .zero
      layer.addSublayer(ring)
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
  }
#endif
