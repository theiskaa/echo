#if os(iOS)
  import EchoUI
  import EchoWire
  import UIKit

  /// What the stage draws over the picture for fingers: the pointer Trackpad mode moves, in the Mac's pointer's shape;
  /// the system's magnifier over a hold; a tap's ring, growing as it fades, which with less motion asked for only
  /// fades; and on the trackpad what it shows under fingers (``PadMarks``).
  @MainActor
  final class StageMarks {
    /// Whether the person asked for less motion.
    var reduceMotion = false {
      didSet {
        pad.reduceMotion = reduceMotion
      }
    }
    /// What the trackpad under the picture shows under fingers.
    let pad: PadMarks
    /// The pointer Trackpad mode draws, in the picture's own view.
    let pointer = CALayer()
    private var shape: PointerShape?
    private var loupe: UITextLoupeSession?
    /// Told where the drawn pointer is, in the picture's own points, as it moves; nil as it hides.
    var pointerMoved: (CGPoint?) -> Void = { _ in }
    // The stage, which the ring and the magnifier go over.
    private weak var stage: UIView?

    /// Marks over `stage`, the drawn pointer in `canvas`, the picture's own view, hidden.
    ///
    /// - Parameters:
    ///   - stage: The stage.
    ///   - canvas: The picture's own view.
    init(over stage: UIView, canvas: UIView) {
      self.stage = stage
      pad = PadMarks(over: stage)
      pointer.isHidden = true
      pointer.shadowColor = UIColor(Colors.cursorEdge).cgColor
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

    /// The drawn pointer takes the Mac's pointer's shape, with its badge for a copy or a link, its hot spot staying
    /// where it is.
    func look(_ shape: PointerShape) {
      guard shape != self.shape else {
        return
      }
      let look = CursorLook.look(shape)
      guard let symbol = Self.symbol(look.symbol, size: TouchLayout.cursor) else {
        return
      }
      let badge = look.badge.flatMap { Self.symbol($0, size: TouchLayout.cursorBadge) }
      let layout = CursorLook.layout(look, symbol: symbol.size, badge: badge?.size)
      self.shape = shape
      let image = UIGraphicsImageRenderer(size: layout.size)
        .image { _ in
          symbol.draw(at: .zero)
          if let badge, let frame = layout.badge {
            badge.draw(in: frame)
          }
        }
      CALayer.atOnce {
        pointer.contents = image.cgImage
        pointer.contentsScale = image.scale
        pointer.bounds = CGRect(origin: .zero, size: layout.size)
        pointer.anchorPoint = layout.anchor
      }
    }

    // An SF Symbol at a size, in the pointer's ink.
    private static func symbol(_ name: String, size: CGFloat) -> UIImage? {
      UIImage(systemName: name, withConfiguration: UIImage.SymbolConfiguration(pointSize: size))?
        .withTintColor(UIColor(Colors.cursorInk), renderingMode: .alwaysOriginal)
    }

    /// The drawn pointer shows at `point` of the picture, or hides.
    ///
    /// - Parameter point: Where its hot spot is, in the picture's own points; nil to hide it.
    func showPointer(at point: CGPoint?) {
      CALayer.atOnce {
        if let point {
          pointer.position = point
        }
        pointer.isHidden = point == nil
      }
      pointerMoved(point)
    }

    /// The drawn pointer keeps its size while the picture's view is scaled by `scale`, as a pinch scales it.
    ///
    /// - Parameter scale: How far the picture's view is scaled; 1 for none.
    func keepSize(under scale: CGFloat) {
      CALayer.atOnce {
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
  }
#endif
