#if os(iOS)
  import EchoFront
  import EchoUI
  import UIKit

  /// The stage's gestures and their order. It makes each for what it does (``StageGesture``), taking a finger's touches
  /// alone for the fingers', a trackpad's or mouse's alone for theirs, the Pencil's alone for its, and scrolls alone
  /// for the scrolls; keeps them, turns the fingers' on and off as control and how fingers point say, and answers for
  /// every one as its delegate, in the order ``GestureOrder`` gives, the scroll view's pan included; any other gesture
  /// is the system's. The scrolls begin only while the person controls the Mac, or with ⌘ held to zoom, the pinch only
  /// as two fingers, the edge swipe only from its band, and in Touch mode two fingers' pan of the Mac only from
  /// Notification Center's band. A finger's landing is told once for
  /// each touch, and a let go cuts every one short. What lands in the room around the picture reaches none of them, but
  /// a finger's as ``GestureOrder`` lets it. A finger that lands while the Pencil is down is a palm's, which none of
  /// them takes. The watch of every finger runs beside them all, as the system's do. A finger on a control over the
  /// picture, and control starting or stopping or the way fingers point changing with fingers down, hold every
  /// finger's gesture off until all lift (``FingerHold``), and either cuts short what the fingers had under way, a tap
  /// waiting on a double tap or a drag included, and a click of the secondary or middle button pressed before, so
  /// nothing one way began carries on the other way. A Pencil's or a pointer's touch
  /// on a control over the picture reaches none of them.
  @MainActor
  final class StageGestures: NSObject, UIGestureRecognizerDelegate {
    /// A finger's touches alone.
    static let fingerTouches = [NSNumber(value: UITouch.TouchType.direct.rawValue)]

    /// Whether a point of the stage is in the room around the picture rather than on it.
    var beside: (CGPoint) -> Bool = { _ in false }
    /// Whether a touch landed on a control over the picture, the zoom hint or the map, while it shows or fades, which
    /// none of the stage's gestures takes.
    var aside: (UITouch) -> Bool = { _ in false }
    /// A touch landed on a control over the picture: told once for each touch.
    var landedAside: () -> Void = {}
    /// Where the Mac's pointer goes for a swipe in from an edge, as its pan would begin; nil outside the bands.
    var edge: (UIPanGestureRecognizer) -> CGPoint? = { _ in nil }
    /// Whether two fingers' pan landed in Notification Center's band at the picture's right edge, as it would begin.
    var fromRightEdge: (UIPanGestureRecognizer) -> Bool = { _ in false }
    /// A finger landed: told once for each touch.
    var landed: (UITouch) -> Void = { _ in }
    /// The fingers' gestures under way were cut short, as a finger landed on a control or control or the mode changed.
    var fingersCut: () -> Void = {}
    /// Whether the Pencil's tip is down, which makes a finger that lands a palm's.
    var pencilDown = false

    // Each gesture the stage made, or knows, by what it does.
    private var kinds: [ObjectIdentifier: StageGesture] = [:]
    // The gestures a let go cuts short.
    private var cut: [UIGestureRecognizer] = []
    // The fingers' gestures, on only as control and the mode say.
    private var fingers: [UIGestureRecognizer] = []
    // The scroll view's own pan, one finger's while watching and two fingers' while controlling.
    private weak var picturePan: UIGestureRecognizer?
    // The trackpad's and wheel's scrolls, which are the Mac's while the person controls it.
    private var scrolls: Set<ObjectIdentifier> = []
    // The primary button's press, held from down to up, which takes no other button's.
    private weak var primaryPress: UIGestureRecognizer?
    // The secondary and middle buttons' clicks, told only as they are let go, which control changing cuts short.
    private var clicks: [UIGestureRecognizer] = []
    // The watch of every finger, which counts them while the fingers' gestures hold off.
    private weak var watcher: FingerWatch?
    // Whether the fingers' gestures hold off until every finger lifts.
    private var hold = FingerHold()
    // When the last finger landed, on the touches' clock.
    private var landing: Duration?
    // How fingers point and whether the person controls the Mac, as the gestures were last set for them; nil until
    // they first are, when the person only watches.
    private var applied: (mode: TouchMode, controlling: Bool)?

    /// How fingers point, as the gestures were last set; nil until they first are.
    var mode: TouchMode? {
      applied?.mode
    }

    /// What a gesture does: one the stage made or knows, else the system's. The scroll view's own pan is two fingers'
    /// pan of the picture while the person controls the Mac in Touch mode, and one finger's otherwise.
    ///
    /// - Returns: What it does.
    func kind(of gesture: UIGestureRecognizer) -> StageGesture {
      if gesture === picturePan {
        return applied?.controlling == true && applied?.mode == .touch ? .picturePan : .pictureScroll
      }
      return kinds[ObjectIdentifier(gesture)] ?? .system
    }

    /// The scroll view's own pan, which the stage's gestures are ordered against.
    func know(picturePan pan: UIGestureRecognizer) {
      picturePan = pan
    }

    /// A finger gesture, made for what it does, on `view`.
    ///
    /// - Parameters:
    ///   - kind: What it does.
    ///   - view: The view it goes on.
    ///   - target: Its target.
    ///   - action: Its action.
    func fingers(_ kind: StageGesture, on view: UIView, target: Any, action: Selector) {
      let gesture: UIGestureRecognizer
      let count = kind.fingers ?? 1
      switch kind {
      case .tap, .twoFingerTap, .threeFingerTap:
        let tap = UITapGestureRecognizer(target: target, action: action)
        tap.numberOfTouchesRequired = count
        gesture = tap
      case .doubleTap:
        // A tap, then a touch held from the moment it lands, however far it moves: a quick lift is the double tap,
        // and a drag the one-finger zoom.
        let second = UILongPressGestureRecognizer(target: target, action: action)
        second.numberOfTapsRequired = 1
        second.minimumPressDuration = .zero
        second.allowableMovement = .greatestFiniteMagnitude
        gesture = second
      case .hold, .twoFingerHold:
        let hold = UILongPressGestureRecognizer(target: target, action: action)
        hold.numberOfTouchesRequired = count
        hold.allowableMovement = StageGesture.holdSlack
        hold.minimumPressDuration = (kind == .hold ? StageGesture.touchHoldTime : StageGesture.holdTime) / .seconds(1)
        gesture = hold
      case .pinch:
        gesture = UIPinchGestureRecognizer(target: target, action: action)
      case .edgeSwipe, .slide, .pictureScroll, .picturePan, .twoFingerScroll, .threeFingerSwipe,
        .pointerDevice, .system:
        let pan = UIPanGestureRecognizer(target: target, action: action)
        pan.minimumNumberOfTouches = count
        pan.maximumNumberOfTouches = count
        gesture = pan
      }
      add(gesture, kind, touches: Self.fingerTouches, on: view, cutShort: true)
      fingers.append(gesture)
    }

    /// A trackpad's, mouse's or the Pencil's gesture on `view`, which a let go cuts short when `cutShort`.
    ///
    /// - Parameters:
    ///   - gesture: The gesture.
    ///   - view: The view it goes on.
    ///   - cutShort: Whether a let go cuts it short.
    ///   - type: What touches it takes: a trackpad's or mouse's, or the Pencil's.
    func pointer(
      _ gesture: UIGestureRecognizer,
      on view: UIView,
      cutShort: Bool,
      from type: UITouch.TouchType = .indirectPointer
    ) {
      add(gesture, .pointerDevice, touches: [NSNumber(value: type.rawValue)], on: view, cutShort: cutShort)
    }

    /// The watch of every finger on `view`, which recognizes nothing and so runs beside every gesture.
    ///
    /// - Parameters:
    ///   - watch: The watch.
    ///   - view: The view it goes on.
    func watch(_ watch: FingerWatch, on view: UIView) {
      watch.allowedTouchTypes = Self.fingerTouches
      watch.cancelsTouchesInView = false
      watch.delegate = self
      view.addGestureRecognizer(watch)
      watcher = watch
    }

    /// Another finger let go of a press one held on the pad: the fingers' gestures under way are cut short, and none
    /// takes a touch until every finger lifts.
    func holdOff() {
      if hold.holdOff() {
        cutFingers()
      }
    }

    /// Every finger lifted from the stage: the fingers' gestures take touches again.
    func fingersLifted() {
      hold.lifted()
    }

    /// A click of the secondary or middle button on `view`, told only as it is let go: control starting or stopping
    /// cuts one under way short, so a click pressed while watching never reaches the Mac once control begins.
    ///
    /// - Parameters:
    ///   - click: The click.
    ///   - view: The view it goes on.
    func click(_ click: UIGestureRecognizer, on view: UIView) {
      pointer(click, on: view, cutShort: false)
      clicks.append(click)
    }

    /// The primary button's press on `view`, held from down to up, which takes the primary button's alone.
    ///
    /// - Parameters:
    ///   - press: The press.
    ///   - view: The view it goes on.
    func primary(_ press: UIGestureRecognizer, on view: UIView) {
      pointer(press, on: view, cutShort: true)
      primaryPress = press
    }

    /// A trackpad's or wheel's scroll on `view`, never a touch's drag, which goes to the Mac only while controlling.
    ///
    /// - Parameters:
    ///   - scroll: The scroll's pan.
    ///   - view: The view it goes on.
    func scroll(_ scroll: UIPanGestureRecognizer, on view: UIView) {
      add(scroll, .pointerDevice, touches: [], on: view, cutShort: true)
      scrolls.insert(ObjectIdentifier(scroll))
    }

    /// Turns the fingers' gestures on and off as control and how fingers point say, when either changed since they
    /// were last set. Either changing cuts short what the fingers have under way, and holds them off until all lift.
    ///
    /// - Parameters:
    ///   - mode: How fingers point.
    ///   - controlling: Whether the person controls the Mac.
    /// - Returns: Whether either changed.
    func apply(_ mode: TouchMode, controlling: Bool) -> Bool {
      guard applied?.mode != mode || applied?.controlling != controlling else {
        return false
      }
      let switched = applied != nil
      applied = (mode, controlling)
      if switched {
        hold.switched(fingersDown: watcher?.isEmpty == false)
        cutFingers()
        Self.cut(clicks)
      }
      for gesture in fingers {
        let on = GestureOrder.isOn(kind(of: gesture), controlling: controlling, mode: mode)
        if gesture.isEnabled != on {
          gesture.isEnabled = on
        }
      }
      return true
    }

    /// Every gesture under way is cut short; each that was on stays on.
    func cutShort() {
      Self.cut(cut)
    }

    func gestureRecognizer(
      _ gestureRecognizer: UIGestureRecognizer,
      shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
    ) -> Bool {
      GestureOrder.together(kind(of: gestureRecognizer), kind(of: other))
    }

    func gestureRecognizer(
      _ gestureRecognizer: UIGestureRecognizer,
      shouldRequireFailureOf other: UIGestureRecognizer
    ) -> Bool {
      GestureOrder.waits(kind(of: gestureRecognizer), for: kind(of: other), controlling: controlling)
    }

    // The scroll view's pan is its own delegate's, so the edge swipe says the pan waits for it.
    func gestureRecognizer(
      _ gestureRecognizer: UIGestureRecognizer,
      shouldBeRequiredToFailBy other: UIGestureRecognizer
    ) -> Bool {
      GestureOrder.waits(kind(of: other), for: kind(of: gestureRecognizer), controlling: controlling)
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
      let watches = gestureRecognizer === watcher
      let at = Duration.seconds(touch.timestamp)
      if landing != at {
        settleLifted()
      }
      if aside(touch) {
        let direct = touch.type == .direct
        if direct, hold.holdOff() {
          cutFingers()
        }
        if landing != at {
          landing = at
          landedAside()
        }
        return GestureOrder.takesAside(watches: watches, direct: direct)
      }
      let reaches = GestureOrder.reachesBeside(
        kind(of: gestureRecognizer),
        controlling: controlling,
        mode: applied?.mode ?? .touch
      )
      if beside(touch.location(in: gestureRecognizer.view)), !(touch.type == .direct && reaches) {
        return false
      }
      guard touch.type == .direct else {
        return true
      }
      guard !pencilDown else {
        return false
      }
      guard !hold.holds else {
        return hold.takes(watches: watches)
      }
      if landing != at {
        landing = at
        landed(touch)
      }
      return true
    }

    // The primary button's press takes only the primary button's, so a secondary or middle click is the tap's alone.
    // Each touch event first lets go of fingers the watch holds that are no longer on the screen: iOS can leave a
    // finger it stopped telling about in a phase still down, which held every gesture but the pointer and a tap off
    // until the session was opened again.
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive event: UIEvent) -> Bool {
      if event.type == .touches, let down = event.allTouches {
        settleLifted(down: down)
      }
      guard gestureRecognizer === primaryPress else {
        return true
      }
      return event.buttonMask.isEmpty || event.buttonMask == .primary
    }

    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
      if scrolls.contains(ObjectIdentifier(gestureRecognizer)) {
        let flags = (gestureRecognizer as? UIPanGestureRecognizer)?.modifierFlags.rawValue ?? 0
        let route = ScrollRoute(controlling: controlling, held: ModifierKeys.modifiers(flags))
        return route != .view && !beside(gestureRecognizer.location(in: gestureRecognizer.view))
      }
      switch kind(of: gestureRecognizer) {
      case .pinch:
        return gestureRecognizer.numberOfTouches == StageGesture.pinch.fingers
      case .edgeSwipe:
        guard let pan = gestureRecognizer as? UIPanGestureRecognizer else {
          return false
        }
        return edge(pan) != nil
      case .twoFingerScroll where !GestureOrder.twoFingersScroll(applied?.mode ?? .touch):
        guard let pan = gestureRecognizer as? UIPanGestureRecognizer else {
          return false
        }
        return fromRightEdge(pan)
      default:
        return true
      }
    }

    // A finger landing counts the fingers whose lift the watch missed as lifted, and with none left down the hold ends.
    // Without it one missed lift, as when the stage left the window under a finger, held every gesture but the watch
    // off until Echo quit: in Trackpad mode only the pointer and a tap still worked.
    private func settleLifted(down: Set<UITouch>? = nil) {
      guard let watcher else {
        return
      }
      let missed = watcher.dropLifted(down: down)
      if missed > 0 {
        let how = down == nil ? "marked lifted" : "gone from the screen"
        Log.stage.notice("Fingers whose lift went unseen, \(how, privacy: .public): \(missed, privacy: .public)")
      }
      if watcher.isEmpty, down == nil || missed > 0 {
        hold.lifted()
      }
    }

    // Every finger's gesture under way is cut short, the pad's stroke told; each that was on stays on.
    private func cutFingers() {
      Self.cut(fingers)
      fingersCut()
    }

    // Each gesture under way is cut short; each that was on stays on.
    private static func cut(_ gestures: [UIGestureRecognizer]) {
      for gesture in gestures where gesture.isEnabled {
        gesture.isEnabled = false
        gesture.isEnabled = true
      }
    }

    // Whether the person controls the Mac, as the gestures were last set.
    private var controlling: Bool {
      applied?.controlling == true
    }

    private func add(
      _ gesture: UIGestureRecognizer,
      _ kind: StageGesture,
      touches: [NSNumber],
      on view: UIView,
      cutShort: Bool
    ) {
      gesture.allowedTouchTypes = touches
      gesture.delegate = self
      view.addGestureRecognizer(gesture)
      kinds[ObjectIdentifier(gesture)] = kind
      if cutShort {
        cut.append(gesture)
      }
    }
  }
#endif
