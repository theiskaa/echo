#if os(iOS)
  import EchoWire
  import UIKit

  extension StageView: UIPencilInteractionDelegate {
    /// The Pencil on the picture: its tip a mouse button in either mode, its hover the Mac's pointer with no click,
    /// and a squeeze a secondary click. Each takes the Pencil's touches alone, and while its tip is down a finger that
    /// lands is a palm's, which no finger's gesture takes. Nothing runs between strokes.
    func addPencil() {
      let tip = UILongPressGestureRecognizer(target: self, action: #selector(pencilPressed(_:)))
      tip.minimumPressDuration = .zero
      let hover = UIHoverGestureRecognizer(target: self, action: #selector(pencilHovered(_:)))
      gestures.pencil(tip, on: self, cutShort: true)
      gestures.pencil(hover, on: self, cutShort: false)
      addInteraction(UIPencilInteraction(delegate: self))
    }

    // As the person set a squeeze: a secondary click where the Pencil hovers, or where its tip last touched, as the
    // squeeze ends; set to a shortcut or to nothing, the system's own runs alone.
    func pencilInteraction(_ interaction: UIPencilInteraction, didReceiveSqueeze squeeze: UIPencilInteraction.Squeeze) {
      guard squeeze.phase == .ended, let input = pane?.input else {
        return
      }
      let size = canvas.bounds.size
      let setting = SqueezeSetting(UIPencilInteraction.preferredSqueezeAction)
      let hovering = squeeze.hoverPose.map { convert($0.location, to: canvas) }
      let tip = pencilTip.map { CGPoint(x: $0.x * size.width, y: $0.y * size.height) }
      guard let point = SqueezeRule.click(setting, hovering: hovering, tip: tip) else {
        return
      }
      if let place = input.pencilSqueezed(at: point, in: size, time: .seconds(CACurrentMediaTime())) {
        showDrawnPointer(place)
        pane?.place(point, in: size)
      }
    }

    // The tip: the primary button goes down where it lands, the pointer follows the stroke with it held, and the lift
    // lets it up; a finger that lands meanwhile is a palm's. At 100% a stroke near an edge glides the picture, as a
    // finger's drag does.
    @objc private func pencilPressed(_ press: UILongPressGestureRecognizer) {
      guard let input = pane?.input else {
        return
      }
      let point = press.location(in: canvas)
      let size = canvas.bounds.size
      switch press.state {
      case .began:
        gestures.palm.pencil(down: true)
        if size.width > 0, size.height > 0 {
          pencilTip = CGPoint(x: point.x / size.width, y: point.y / size.height)
        }
        if let place = input.pencilPressed(at: point, in: size, time: .seconds(CACurrentMediaTime())) {
          showDrawnPointer(place)
          pane?.place(point, in: size)
        }
      case .changed:
        showDrawnPointer(input.pencilMoved(to: point, in: size))
        followFinger(press.location(in: self))
      case .ended, .cancelled, .failed:
        gestures.palm.pencil(down: false)
        input.release(Click.primary, at: point, in: size)
        followFinger(nil)
      default:
        break
      }
    }

    // The Pencil hovering moves the Mac's pointer, with no click, so the Mac's hover states show before the tip lands.
    @objc private func pencilHovered(_ hover: UIHoverGestureRecognizer) {
      guard let input = pane?.input, hover.state == .began || hover.state == .changed else {
        return
      }
      showDrawnPointer(input.pencilMoved(to: hover.location(in: canvas), in: canvas.bounds.size))
    }

    // The Pencil is touch: in Trackpad mode the drawn pointer goes where it took the Mac's pointer.
    private func showDrawnPointer(_ place: TouchInput.Place?) {
      if case .pointer(let at) = place {
        marks.showPointer(at: at)
      }
    }
  }
#endif
