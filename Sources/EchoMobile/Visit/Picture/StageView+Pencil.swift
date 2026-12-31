#if os(iOS)
  import EchoWire
  import UIKit

  extension StageView: UIPencilInteractionDelegate {
    /// The Pencil on the picture, as touch: its tip a mouse button in either mode, its hover the Mac's pointer with no
    /// click, and a squeeze a secondary click. Each takes the Pencil's touches alone, and while its tip is down a
    /// finger that lands is a palm's, which no finger's gesture takes.
    func addPencil() {
      let tip = UILongPressGestureRecognizer(target: self, action: #selector(pencilPressed(_:)))
      tip.minimumPressDuration = .zero
      let hover = UIHoverGestureRecognizer(target: self, action: #selector(pencilHovered(_:)))
      gestures.pointer(tip, on: self, cutShort: true, from: .pencil)
      gestures.pointer(hover, on: self, cutShort: false, from: .pencil)
      addInteraction(UIPencilInteraction(delegate: self))
    }

    // A tool's action set for a squeeze is the Mac's context menu: two fingers' tap at the Mac's pointer, where the
    // Pencil's hover or tip left it. Set to a shortcut or to nothing, the system's own runs alone.
    func pencilInteraction(_ interaction: UIPencilInteraction, didReceiveSqueeze squeeze: UIPencilInteraction.Squeeze) {
      let action = UIPencilInteraction.preferredSqueezeAction
      guard action != .runSystemShortcut, action != .ignore, let input = pane?.input else {
        return
      }
      switch squeeze.phase {
      case .began:
        input.squeezeBegan()
        return
      case .ended:
        guard input.squeezeEnded() else {
          return
        }
      case .cancelled:
        _ = input.squeezeEnded()
        return
      default:
        return
      }
      let size = canvas.bounds.size
      let point = input.pointerPoint(in: size)
      let time = Duration.seconds(CACurrentMediaTime())
      guard input.tap(Click.secondary, at: point, in: size, time: time, fingers: false) != nil else {
        return
      }
      showDrawnPointer(at: point, in: size)
      pane?.place(point, in: size)
    }

    // At 100% a stroke near an edge glides the picture, as a finger's drag does.
    @objc private func pencilPressed(_ press: UILongPressGestureRecognizer) {
      let point = pictureLocation(press)
      let size = canvas.bounds.size
      switch press.state {
      case .began where pane?.input.talk?.fixWord(press.location(in: nil)) == true:
        break
      case .began:
        gestures.pencilDown = true
        scrollsItself()
        click(Click.primary, at: point, in: size, by: .touch)
        macTouched()
        showDrawnPointer(at: point, in: size)
      case .changed:
        pane?.input.move(to: point, in: size, by: .touch)
        showDrawnPointer(at: point, in: size)
        followFinger(press.location(in: self))
      case .ended, .cancelled, .failed:
        gestures.pencilDown = false
        scrollsItself()
        pane?.input.release(Click.primary, at: point, in: size)
        followFinger(nil)
      default:
        break
      }
    }

    @objc private func pencilHovered(_ hover: UIHoverGestureRecognizer) {
      guard hover.state == .began || hover.state == .changed, onPicture(hover.location(in: self)) else {
        return
      }
      let point = pictureLocation(hover)
      let size = canvas.bounds.size
      pane?.input.move(to: point, in: size, by: .touch)
      showDrawnPointer(at: point, in: size)
    }

    // In Trackpad mode while controlling, the drawn pointer goes where the Pencil took the Mac's pointer.
    private func showDrawnPointer(at point: CGPoint, in size: CGSize) {
      guard let input = pane?.input, input.controlling, case .pointer(let at) = input.place(point, in: size) else {
        return
      }
      marks.showPointer(at: at)
    }
  }
#endif
