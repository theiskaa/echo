#if os(iOS)
  import EchoUI
  import UIKit

  /// What the trackpad under the picture shows under fingers, inside the pad and clipped to its corner: a soft press
  /// under each finger, in the accent while it drags, which fades as it lifts; a short trail behind a moving finger,
  /// which fades once the finger rests or lifts, and none with less motion asked for; while a stroke from the strip
  /// scrolls, its groove lit in the accent and a thumb riding under the finger, which fade a moment after the last
  /// scroll; and a tap in the corner, which lights the corner inside its arc and opens a ring from the finger.
  @MainActor
  final class PadMarks {
    // The middle of a press, in its own unit square, where its light is strongest.
    private static let middle = CGPoint(x: 0.5, y: 0.5)
    /// Whether the person asked for less motion.
    var reduceMotion = false
    // The pad's own room on the stage, which holds every mark and clips them to its corner.
    private let room = CALayer()
    // The press under each finger, by its touch.
    private var presses: [ObjectIdentifier: CAGradientLayer] = [:]
    // The trail behind each finger, by its touch, with the points it runs through, last the finger's.
    private var trails: [ObjectIdentifier: (layer: CAShapeLayer, points: [CGPoint])] = [:]
    // The strip's groove lit, and its thumb.
    private let groove = CALayer()
    private let thumb = CALayer()
    private weak var stage: UIView?

    /// Marks over `stage`, none showing.
    ///
    /// - Parameter stage: The stage.
    init(over stage: UIView) {
      self.stage = stage
      room.masksToBounds = true
      room.cornerRadius = MainLayout.screenRadius
      room.cornerCurve = .continuous
      for layer in [groove, thumb] {
        layer.opacity = .zero
        room.addSublayer(layer)
      }
      thumb.cornerRadius = TouchLayout.stripThumb.width / 2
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
      let ink = dragging ? tint : UIColor(dark ? Palette.contactInkDark : Palette.contactInkLight)
      let strengths = dark ? Palette.contactDark : Palette.contactLight
      front()
      at {
        room.frame = pad
        for (finger, point) in fingers {
          let here = CGPoint(x: point.x - pad.minX, y: point.y - pad.minY)
          let press = presses[finger] ?? newPress()
          presses[finger] = press
          press.colors = strengths.map { ink.withAlphaComponent($0).cgColor } + [ink.withAlphaComponent(.zero).cgColor]
          press.position = here
          if !reduceMotion {
            trail(finger, to: here, ink: ink.withAlphaComponent(dark ? Palette.trailDark : Palette.trailLight))
          }
        }
      }
    }

    /// A stroke from the strip scrolls: its groove lights in the accent and the thumb rides under the finger, along
    /// the groove; with no finger, both fade a moment after the last scroll.
    ///
    /// - Parameters:
    ///   - finger: Where the finger is, on the stage; nil as the scroll ends.
    ///   - places: The pad's places, on the stage.
    ///   - pad: The pad, on the stage.
    func scrolls(at finger: CGPoint?, places: PadPlaces, pad: CGRect) {
      guard let stage else {
        return
      }
      guard let finger else {
        fade(groove, after: TouchLayout.placeLinger, keep: true)
        fade(thumb, after: TouchLayout.placeLinger, keep: true)
        return
      }
      let tint: UIColor = stage.tintColor
      let (top, foot) = places.groove
      let size = TouchLayout.stripThumb
      let y = min(max(finger.y, top.y + size.height / 2), foot.y - size.height / 2)
      front()
      at {
        room.frame = pad
        groove.backgroundColor = tint.withAlphaComponent(Palette.grooveLit).cgColor
        groove.frame = CGRect(
          x: top.x - pad.minX - TouchLayout.padLine / 2,
          y: top.y - pad.minY,
          width: TouchLayout.padLine,
          height: foot.y - top.y
        )
        thumb.backgroundColor = tint.cgColor
        thumb.frame = CGRect(
          x: places.strip.midX - pad.minX - size.width / 2,
          y: y - pad.minY - size.height / 2,
          width: size.width,
          height: size.height
        )
        for layer in [groove, thumb] {
          layer.removeAllAnimations()
          layer.opacity = 1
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
      corner.fillColor = tint.withAlphaComponent(Palette.cornerFlash).cgColor
      let arc = CAShapeLayer()
      arc.path = places.arc.applying(shift).cgPath
      arc.fillColor = nil
      arc.strokeColor = tint.withAlphaComponent(Palette.cornerFlashArc).cgColor
      arc.lineWidth = TouchLayout.padLine
      let ring = CAShapeLayer()
      let radius = TouchLayout.cornerRing / 2
      ring.path = UIBezierPath(ovalIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2)).cgPath
      ring.fillColor = nil
      ring.strokeColor = tint.withAlphaComponent(Palette.cornerFlashArc).cgColor
      ring.lineWidth = TouchLayout.cursorEdge
      ring.position = CGPoint(x: point.x - pad.minX, y: point.y - pad.minY)
      front()
      at {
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

    // A finger's trail reaches it at `point`, as far back along its path as a trail reaches, and fades once it rests.
    private func trail(_ finger: ObjectIdentifier, to point: CGPoint, ink: UIColor) {
      var trail = trails[finger] ?? (newTrail(), [])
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

    // A finger's press, round and soft to its edge.
    private func newPress() -> CAGradientLayer {
      let press = CAGradientLayer()
      press.type = .radial
      press.startPoint = Self.middle
      press.endPoint = CGPoint(x: 1, y: 1)
      press.locations = TouchLayout.contactSteps.map { NSNumber(value: Double($0)) }
      press.bounds = CGRect(origin: .zero, size: CGSize(width: TouchLayout.contact, height: TouchLayout.contact))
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

    // A mark fades after `wait`, then goes, unless it is kept to show again.
    private func fade(
      _ layer: CALayer,
      after wait: Double,
      over time: Double = TouchLayout.contactOut,
      keep: Bool = false
    ) {
      let fade = CABasicAnimation(keyPath: "opacity")
      fade.fromValue = layer.presentation()?.opacity ?? layer.opacity
      fade.toValue = 0
      fade.beginTime = CACurrentMediaTime() + wait
      fade.duration = time
      fade.fillMode = .backwards
      fade.timingFunction = CAMediaTimingFunction(name: .easeOut)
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

    // Changes take effect at once, without the implicit animation a sublayer's changes get.
    private func at(_ change: () -> Void) {
      CATransaction.begin()
      CATransaction.setDisableActions(true)
      change()
      CATransaction.commit()
    }
  }
#endif
