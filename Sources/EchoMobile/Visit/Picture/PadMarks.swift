#if os(iOS)
  import EchoUI
  import UIKit

  /// What the trackpad under the picture shows under fingers, inside the pad and clipped to its corner: a flat press
  /// under each finger, a disc with a crisp ring and no glow, in the accent while it drags, which fades as it lifts;
  /// a short trail behind a moving finger, which fades once the finger rests or lifts, and none with less motion asked
  /// for; a tap in the corner, which lights the corner inside its arc and opens a ring from the finger; and while a
  /// drag's button stays down with no finger, a ring in the accent where it lifted, fading as its grace runs out, with
  /// less motion too, or held while the lock holds it.
  @MainActor
  final class PadMarks {
    #if DEBUG
      /// The name each finger's press layer carries in a debug build, by which a test tells it from the pad's other
      /// marks.
      static let pressName = "press"
    #endif

    /// Whether the person asked for less motion.
    var reduceMotion = false
    // The pad's own room on the stage, which holds every mark and clips them to its corner.
    private let room = CALayer()
    // The press under each finger, by its touch.
    private var presses: [ObjectIdentifier: CAShapeLayer] = [:]
    /// The trail behind each finger, by its touch, with the points it runs through, last the finger's.
    private(set) var trails: [ObjectIdentifier: (layer: CAShapeLayer, points: [CGPoint])] = [:]
    // The ring where a drag's finger lifted while its button stays down.
    private var heldRing: CAShapeLayer?
    private weak var stage: UIView?

    /// Marks over `stage`, none showing.
    ///
    /// - Parameter stage: The stage.
    init(over stage: UIView) {
      self.stage = stage
      room.masksToBounds = true
      room.cornerRadius = MainLayout.screenRadius
      room.cornerCurve = .continuous
      stage.layer.addSublayer(room)
    }

    /// The presses and trails follow the fingers on the pad: a finger that landed gets a press, one that moved takes
    /// it along and draws its trail, and one that lifted leaves both to fade.
    ///
    /// - Parameters:
    ///   - fingers: Where each finger down on the pad is, on the stage, by its touch; none off it.
    ///   - pad: The pad, on the stage.
    ///   - dragging: Whether a finger drags, which presses them in the accent.
    func light(_ fingers: [ObjectIdentifier: CGPoint], on pad: CGRect?, dragging: Bool) {
      guard let stage else {
        return
      }
      for (finger, press) in presses where fingers[finger] == nil {
        presses[finger] = nil
        fade(press, after: .zero)
      }
      for (finger, trail) in trails where fingers[finger] == nil {
        trails[finger] = nil
        fade(trail.layer, after: .zero)
      }
      guard let pad, !fingers.isEmpty else {
        return
      }
      let dark = stage.traitCollection.userInterfaceStyle == .dark
      let tint: UIColor = stage.tintColor
      let ink = dragging ? tint : UIColor(dark ? Colors.contactInkDark : Colors.contactInkLight)
      let strength = ContactStrength(dark: dark, strong: stage.traitCollection.accessibilityContrast == .high)
      front()
      CALayer.atOnce {
        room.frame = pad
        for (finger, point) in fingers {
          let here = CGPoint(x: point.x - pad.minX, y: point.y - pad.minY)
          let press = presses[finger] ?? newPress()
          presses[finger] = press
          press.fillColor = ink.withAlphaComponent(strength.fill).cgColor
          press.strokeColor = ink.withAlphaComponent(strength.ring).cgColor
          press.position = here
          if !reduceMotion {
            trail(finger, to: here, ink: ink.withAlphaComponent(strength.trail))
          }
        }
      }
    }

    /// A tap in the corner right-clicked: the corner lights inside its arc in the accent and a ring opens from the
    /// finger, both fading; with less motion the ring only fades.
    ///
    /// - Parameters:
    ///   - point: Where the finger tapped, on the stage.
    ///   - places: The pad's places, on the stage.
    ///   - pad: The pad, on the stage.
    func cornerTapped(at point: CGPoint, places: PadPlaces, pad: CGRect) {
      guard let stage else {
        return
      }
      let tint: UIColor = stage.tintColor
      let shift = CGAffineTransform(translationX: -pad.minX, y: -pad.minY)
      let corner = CAShapeLayer()
      corner.path = places.cornerInside.applying(shift).cgPath
      corner.fillColor = tint.withAlphaComponent(Colors.cornerFlash).cgColor
      let arc = CAShapeLayer()
      arc.path = places.arc.applying(shift).cgPath
      arc.fillColor = nil
      arc.strokeColor = tint.withAlphaComponent(Colors.cornerFlashArc).cgColor
      arc.lineWidth = TouchLayout.padLine
      let ring = CAShapeLayer()
      let radius = TouchLayout.cornerRing / 2
      ring.path = UIBezierPath(ovalIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2)).cgPath
      ring.fillColor = nil
      ring.strokeColor = tint.withAlphaComponent(Colors.cornerFlashArc).cgColor
      ring.lineWidth = TouchLayout.cursorEdge
      ring.position = CGPoint(x: point.x - pad.minX, y: point.y - pad.minY)
      front()
      CALayer.atOnce {
        room.frame = pad
        for layer in [corner, arc, ring] {
          room.addSublayer(layer)
        }
      }
      for layer in [corner, arc] {
        fade(layer, after: .zero, over: TouchLayout.placeLinger)
      }
      if !reduceMotion {
        let grow = CABasicAnimation(keyPath: "transform.scale")
        grow.fromValue = TouchLayout.ringFrom
        grow.toValue = 1
        grow.duration = TouchLayout.placeLinger
        grow.timingFunction = CAMediaTimingFunction(name: .easeOut)
        ring.add(grow, forKey: nil)
      }
      fade(ring, after: .zero, over: TouchLayout.placeLinger)
    }

    /// A drag's button stays down with no finger on the pad: a ring in the accent stands where the finger lifted, and
    /// fades away over `fading` seconds as its grace runs out, or holds while the lock holds the button. Nil `point`
    /// takes it away at once, as a finger came back or the button came up.
    ///
    /// - Parameters:
    ///   - point: Where the finger lifted, on the stage; nil for no ring.
    ///   - pad: The pad, on the stage.
    ///   - fading: How long it takes to fade, the grace left; nil while the lock holds it.
    func hold(at point: CGPoint?, on pad: CGRect?, fading: Double?) {
      heldRing?.removeFromSuperlayer()
      heldRing = nil
      guard let stage, let point, let pad else {
        return
      }
      let tint: UIColor = stage.tintColor
      let ring = CAShapeLayer()
      let radius = TouchLayout.heldRing / 2
      ring.path = UIBezierPath(ovalIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2)).cgPath
      ring.fillColor = tint.withAlphaComponent(Colors.heldFill).cgColor
      ring.strokeColor = tint.withAlphaComponent(Colors.cornerFlashArc).cgColor
      ring.lineWidth = TouchLayout.cursorEdge
      front()
      CALayer.atOnce {
        room.frame = pad
        ring.position = CGPoint(x: point.x - pad.minX, y: point.y - pad.minY)
        room.addSublayer(ring)
      }
      heldRing = ring
      if let fading {
        fade(ring, after: .zero, over: fading, evenly: true)
      }
    }

    // A finger's trail reaches it at `point`, as far back along its path as a trail reaches, and fades once it rests.
    private func trail(_ finger: ObjectIdentifier, to point: CGPoint, ink: UIColor) {
      var trail = trails[finger] ?? (newTrail(), [])
      // A finger resting as another moves is told at the same place again, which adds no point and lets its trail fade.
      guard trail.points.last != point else {
        return
      }
      trail.points.append(point)
      var length = CGFloat.zero
      var kept = [trail.points[trail.points.count - 1]]
      for index in stride(from: trail.points.count - 2, through: 0, by: -1) {
        let next = trail.points[index]
        let last = kept[kept.count - 1]
        length += hypot(next.x - last.x, next.y - last.y)
        kept.append(next)
        if length >= TouchLayout.trailLength {
          break
        }
      }
      trail.points = kept.reversed()
      let path = UIBezierPath()
      path.move(to: trail.points[0])
      for next in trail.points.dropFirst() {
        path.addLine(to: next)
      }
      trail.layer.path = path.cgPath
      trail.layer.strokeColor = ink.cgColor
      trail.layer.removeAllAnimations()
      trail.layer.opacity = 1
      fade(trail.layer, after: TouchLayout.trailRest, keep: true)
      trails[finger] = trail
    }

    // A finger's press: a flat disc, a fingertip across, with a crisp ring at its edge.
    private func newPress() -> CAShapeLayer {
      let press = CAShapeLayer()
      #if DEBUG
        press.name = Self.pressName
      #endif
      let radius = (TouchLayout.contact - TouchLayout.contactRing) / 2
      press.path = UIBezierPath(ovalIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2)).cgPath
      press.lineWidth = TouchLayout.contactRing
      room.addSublayer(press)
      return press
    }

    // A finger's trail, wide, soft and round at its ends, under the presses.
    private func newTrail() -> CAShapeLayer {
      let trail = CAShapeLayer()
      trail.fillColor = nil
      trail.lineWidth = TouchLayout.trail
      trail.lineCap = .round
      trail.lineJoin = .round
      room.insertSublayer(trail, at: .zero)
      return trail
    }

    // A mark fades after `wait`, then goes, unless it is kept to show again; evenly where it counts time down.
    private func fade(
      _ layer: CALayer,
      after wait: Double,
      over time: Double = TouchLayout.contactOut,
      keep: Bool = false,
      evenly: Bool = false
    ) {
      let fade = CABasicAnimation(keyPath: "opacity")
      fade.fromValue = layer.presentation()?.opacity ?? layer.opacity
      fade.toValue = 0
      fade.beginTime = CACurrentMediaTime() + wait
      fade.duration = time
      fade.fillMode = .backwards
      fade.timingFunction = CAMediaTimingFunction(name: evenly ? .linear : .easeOut)
      CATransaction.begin()
      if !keep {
        CATransaction.setCompletionBlock { layer.removeFromSuperlayer() }
      }
      layer.opacity = .zero
      layer.add(fade, forKey: "fade")
      CATransaction.commit()
    }

    // The marks' room stands over everything else on the stage, as views come onto it after the marks were made.
    private func front() {
      if let stage, stage.layer.sublayers?.last !== room {
        stage.layer.addSublayer(room)
      }
    }
  }
#endif
