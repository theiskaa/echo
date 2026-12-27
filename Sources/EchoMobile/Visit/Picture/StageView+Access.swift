#if os(iOS)
  import EchoFront
  import EchoWire
  import UIKit

  extension StageView {
    /// VoiceOver's ways to zoom: Zoom In and Zoom Out a step, Fit and Actual size, each as a key would, named as the
    /// zoom hint names those zooms.
    ///
    /// - Parameter fit: Fit's name.
    /// - Returns: The actions.
    func zoomActions(fit: String) -> [UIAccessibilityCustomAction] {
      [
        UIAccessibilityCustomAction(name: MobileWords.zoomIn) { [weak self] _ in self?.pane?.step(in: true) ?? false },
        UIAccessibilityCustomAction(name: MobileWords.zoomOut) { [weak self] _ in
          self?.pane?.step(in: false) ?? false
        },
        UIAccessibilityCustomAction(name: fit) { [weak self] _ in self?.zoom(to: .fit) == .zooms },
        UIAccessibilityCustomAction(name: MobileWords.actualSize) { [weak self] _ in
          self?.zoom(to: .zoomed(1)) == .zooms
        },
      ]
    }

    /// What VoiceOver says of the stage as it reads it: where the visit stands, the zoom as the hint says it, and past
    /// Fit where the view's middle stands on the display.
    override var accessibilityValue: String? {
      get {
        guard let pane, let chrome = pane.chrome else {
          return nil
        }
        let part = layout.flatMap { shownPart($0) }
        let middle = part.map { CGPoint(x: $0.midX, y: $0.midY) }
        return ViewerWords.pictureValue(chrome, zoom: pane.zoom, fit: pane.fit, middle: middle)
      }
      set {
        super.accessibilityValue = newValue
      }
    }

    /// How VoiceOver passes touches on: while the person controls the Mac only once they double-tap the picture, so a
    /// finger looking for a button never moves the Mac's pointer or clicks there; while they watch at once, as nothing
    /// reaches the Mac.
    override var accessibilityDirectTouchOptions: UIAccessibility.DirectTouchOptions {
      get {
        pane?.input.controlling == true ? .requiresActivation : []
      }
      set {
        super.accessibilityDirectTouchOptions = newValue
      }
    }

    /// What VoiceOver says a finger does once touches go to the Mac, and how to start; nothing while watching.
    override var accessibilityHint: String? {
      get {
        guard let pane, let chrome = pane.chrome, pane.input.controlling else {
          return nil
        }
        return MobileWords.controlHint(chrome.name, pointing: pane.input.touchMode)
      }
      set {
        super.accessibilityHint = newValue
      }
    }

    /// VoiceOver's actions on the stage: while the person controls the Mac, Right Click at the pointer, as the pad's
    /// corner and a hold do, and on the trackpad Start Drag there, or Drop while it holds; its ways to zoom; and while
    /// zoomed past Fit, the map's buttons that show (``StageMapButtons``), which it can't come to inside the stage, and
    /// its ways to move the view.
    override var accessibilityCustomActions: [UIAccessibilityCustomAction]? {
      get {
        let zoomed = layout.map { !$0.fits } ?? false
        let controlling = pane?.input.controlling == true
        let drag = pane?.input.padIsLive == true ? [pane?.input.padHolds == true ? dropAction : startDragAction] : []
        return (controlling ? [rightClickAction] + drag : []) + zoomActions + (zoomed ? mapActions + moveActions : [])
      }
      set {
        super.accessibilityCustomActions = newValue
      }
    }

    // The map's buttons that show while zoomed, by the rules that show them.
    private var mapActions: [UIAccessibilityCustomAction] {
      guard let pane else {
        return []
      }
      let typing = pane.keyboardUp
      return (ZoomMap.offers(zoomed: true, typing: typing, asked: pane.mapAsked) ? [showMapAction] : [])
        + (ZoomMap.offersBack(zoomed: true, typing: typing, clicked: pane.input.lastClick != nil)
          ? [backToClickAction] : [])
    }

    /// Right Click, as VoiceOver asks: a right click where the Mac's pointer was last sent.
    ///
    /// - Returns: Whether it clicked; not while watching.
    @discardableResult
    func rightClickAtPointer() -> Bool {
      guard let input = pane?.input else {
        return false
      }
      let size = canvas.bounds.size
      let time = Duration.seconds(CACurrentMediaTime())
      return input.tap(Click.secondary, at: input.pointerPoint(in: size), in: size, time: time, fingers: false) != nil
    }

    /// VoiceOver's ways to move the view while zoomed: up, down, left and right, each by most of what shows.
    ///
    /// - Returns: The actions.
    func viewMoves() -> [UIAccessibilityCustomAction] {
      let moves = [
        (MobileWords.moveViewUp, CGVector(dx: .zero, dy: -1)),
        (MobileWords.moveViewDown, CGVector(dx: .zero, dy: 1)),
        (MobileWords.moveViewLeft, CGVector(dx: -1, dy: .zero)),
        (MobileWords.moveViewRight, CGVector(dx: 1, dy: .zero)),
      ]
      return moves.map { name, way in
        UIAccessibilityCustomAction(name: name) { [weak self] _ in self?.moveView(way) ?? false }
      }
    }

    /// Moves the zoomed view by most of what shows, `way`, as VoiceOver asks, and says where it shows now.
    ///
    /// - Parameter way: Which way, as a unit step across or down.
    /// - Returns: Whether it moved; not at Fit, nor at the display's edge that way.
    @discardableResult
    func moveView(_ way: CGVector) -> Bool {
      guard zooming.isIdle, let layout, !layout.fits else {
        return false
      }
      let now = scroller.contentOffset
      let room = uncovered.size
      let step = CGPoint(x: room.width * way.dx * Self.moveShare, y: room.height * way.dy * Self.moveShare)
      guard moveByHand(to: layout.offset(CGPoint(x: now.x + step.x, y: now.y + step.y), room: room)) else {
        return false
      }
      if let said = accessibilityValue {
        AccessibilityNotification.PageScrolled(said)
          .post()
      }
      return true
    }

    /// Moves the zoomed view straight to `middle`, as shares of the display, in the middle of what shows, as a drag in
    /// the map asks at the zoom that shows. The finger is still down: what shows is the part wanted, asked once it
    /// rests or lifts (``moves(to:heading:live:)``).
    ///
    /// - Parameter middle: The place.
    /// - Returns: Whether it could: not at Fit, nor while a zoom moves the view.
    func jump(to middle: CGPoint) -> Bool {
      guard zooming.isIdle, let layout, !layout.fits else {
        return false
      }
      let room = uncovered.size
      let offset = layout.offset(ShownPart.offset(middle: middle, room: room, picture: layout.size), room: room)
      if moveByHand(to: offset, resting: false) {
        pane?.panMoved()
      }
      return true
    }

    // The person moved the view to `offset`, by the map or VoiceOver: it is theirs, so the caret isn't followed until
    // they type, and Trackpad mode's pointer comes into sight with it. Where it rests there, the Mac is asked once for
    // what shows; otherwise it is the part wanted while the view moves on.
    @discardableResult
    private func moveByHand(to offset: CGPoint, resting: Bool = true) -> Bool {
      guard offset != scroller.contentOffset else {
        return false
      }
      let from = scroller.contentOffset
      stopFollowing()
      pane?.movedByHand(to: nil)
      padViewMoved()
      scroll(to: offset, by: .hand)
      if resting {
        rests(at: offset)
      } else {
        moves(to: offset, heading: Self.way(CGVector(dx: offset.x - from.x, dy: offset.y - from.y)))
      }
      keepPointerInSight()
      return true
    }

    // How much of what shows a move by VoiceOver goes, leaving a little of what showed in sight to keep one's place.
    private static let moveShare: CGFloat = 0.8
  }
#endif
