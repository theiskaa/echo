#if os(iOS)
  import EchoFront
  import EchoUI
  import UIKit

  /// The stage's gestures and their order. It makes each for what it does (``StageGesture``), taking a finger's touches
  /// alone for the fingers', a trackpad's or mouse's alone for theirs, the Pencil's alone for its, and scrolls alone
  /// for the scrolls; keeps them, turns the fingers' on and off as control and how fingers point say, and answers for
  /// every one as its delegate, in the order ``GestureOrder`` gives, the scroll view's pan included; any other gesture
  /// is the system's. The scrolls begin only while the person controls the Mac, or with ⌘ held to zoom, the pinch only
  /// as two fingers, the edge swipe only from its band, the swipe at a side only in full screen and at one, and in
  /// Touch mode two fingers' pan of the Mac only from Notification Center's band. A finger's landing is told once for
  /// each touch, and a let go cuts every one short. What lands in the room around the picture reaches none of them, but
  /// a finger's as ``GestureOrder`` lets it. A finger that lands while the Pencil is down is a palm's, which none of
  /// them takes. The watch of every finger runs beside them all, as the system's do but its swipe back, which takes a
  /// finger from every one. A finger on a control over the picture, and control starting or stopping or the way fingers
  /// point changing with fingers down, hold every finger's gesture off until all lift (``FingerHold``), and either cuts
  /// short what the fingers had under way, a tap waiting on a double tap or a drag included, and a click of the
  /// secondary or middle button pressed before, so nothing one way began carries on the other way. A Pencil's or a
  /// pointer's touch on a control over the picture reaches none of them. The fingers' gestures are made anew as control
  /// starts, and once every finger lifts after iOS lost one.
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
    /// The fingers' gestures were made anew, as may whatever else holds a finger iOS lost.
    var renewed: () -> Void = {}
    /// Whether one finger's pan swipes at a side of full screen, as it would begin.
    var atSide: (UIPanGestureRecognizer) -> Bool = { _ in false }
    /// Whether one finger's swipe at a side is on: only in full screen, so nowhere else does a gesture wait for it.
    var takesSides = false {
      didSet {
        guard takesSides != oldValue else {
          return
        }
        for (gesture, _) in fingers where kind(of: gesture) == .sideSwipe {
          gesture.isEnabled = takesSides
        }
      }
    }
    /// Whether the Pencil's tip is down, which makes a finger that lands a palm's.
    var pencilDown = false

    // Each gesture the stage made, or knows, by what it does.
    private var kinds: [ObjectIdentifier: StageGesture] = [:]
    // The gestures a let go cuts short.
    private var cut: [UIGestureRecognizer] = []
    // The fingers' gestures, on only as control and the mode say, each with its action, so it can be made anew.
    private var fingers: [(gesture: UIGestureRecognizer, action: Selector)] = []
    // The scroll view's own pan, one finger's while watching and two fingers' while controlling.
    private weak var picturePan: UIGestureRecognizer?
    // The secondary and middle buttons' clicks, told only as they are let go, which control changing cuts short.
    private var clicks: [UIGestureRecognizer] = []
    // The watch of every finger, which counts them while the fingers' gestures hold off.
    private weak var watcher: FingerWatch?
    // Whether iOS lost a finger since the fingers' gestures were last made anew.
    private var fingerLost = false
    // Whether the last fingers were taken while still on the screen, as iOS's swipe back takes them, until one lands.
    private var fingersTaken = false
    // Whether the fingers' gestures hold off until every finger lifts.
    private var hold = FingerHold()
    // When a touch last landed on a control over the picture, on the touches' clock.
    private var asideAt: Duration?
    // How fingers point and whether the person controls the Mac, as the gestures were last set for them; nil until
    // they first are, when the person only watches.
    private var applied: (mode: TouchMode, controlling: Bool)?

    /// How fingers point, as the gestures were last set; nil until they first are.
    var mode: TouchMode? {
      applied?.mode
    }

    /// What a gesture does: one the stage made or knows, else iOS's swipe back or another of the system's. The scroll
    /// view's own pan is two fingers' pan of the picture while the person controls the Mac in Touch mode, and one
    /// finger's otherwise.
    ///
    /// - Returns: What it does.
    func kind(of gesture: UIGestureRecognizer) -> StageGesture {
      if gesture === picturePan {
        return applied?.controlling == true && applied?.mode == .touch ? .picturePan : .pictureScroll
      }
      return kinds[ObjectIdentifier(gesture)] ?? (gesture.swipesBack ? .swipeBack : .system)
    }

    /// The scroll view's own pan, which the stage's gestures are ordered against.
    func know(picturePan pan: UIGestureRecognizer) {
      picturePan = pan
    }

    /// A finger gesture, made for what it does, on `view`.
    ///
    /// - Parameters:
    ///   - kind: What it does.
    ///   - view: The view it goes on, which is its target.
    ///   - action: Its action.
    func fingers(_ kind: StageGesture, on view: UIView, action: Selector) {
      fingers.append((finger(kind, on: view, action: action), action))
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

    /// The watch of every finger on `view`, which recognizes nothing and so runs beside every gesture but iOS's swipe
    /// back, which takes its fingers. It goes on before the fingers' gestures, so a finger is counted, and any iOS lost
    /// let go of, before they take it.
    ///
    /// - Parameters:
    ///   - watch: The watch.
    ///   - view: The view it goes on.
    func watch(_ watch: FingerWatch, on view: UIView) {
      watch.allowedTouchTypes = Self.fingerTouches
      watch.cancelsTouchesInView = false
      watch.delegate = self
      watch.lost = { [weak self] in self?.fingerLost = true }
      watch.taken = { [weak self] in self?.fingersTaken = true }
      watch.landing = { [weak self] in self?.tellLanding($0) }
      view.addGestureRecognizer(watch)
      kinds[ObjectIdentifier(watch)] = .watch
      watcher = watch
    }

    /// Whether the fingers' gestures hold off until every finger lifts, as after control starts or stops under them.
    var holdsOff: Bool {
      hold.holds
    }

    /// Another finger let go of a press one held on the pad: the fingers' gestures under way are cut short, and none
    /// takes a touch until every finger lifts.
    func holdOff() {
      if hold.holdOff() {
        cutFingers()
      }
    }

    /// Every finger lifted from the stage: the fingers' gestures take touches again, made anew if iOS lost a finger.
    func fingersLifted() {
      hold.lifted()
      // Unstructured: UIKit resets its gestures only once the touch event is over, so they are looked at a turn later.
      // It runs to its end on its own, and does nothing with a finger down again.
      Task { [weak self] in
        self?.renewIfNeeded()
      }
    }

    /// Whether one of the fingers' gestures is stuck, asked with no finger on the stage: under way, or still holding a
    /// finger. A tap waiting for the double tap to fail holds its finger past the lift and is about to act, so a tap is
    /// stuck only once it failed or was cancelled.
    ///
    /// - Parameters:
    ///   - kind: What it does.
    ///   - state: Its state.
    ///   - touches: How many fingers it holds.
    /// - Returns: Whether it is.
    static func isStuck(_ kind: StageGesture, in state: UIGestureRecognizer.State, touches: Int) -> Bool {
      switch state {
      case .began, .changed: true
      case .possible, .ended: touches > 0 && ![.tap, .twoFingerTap, .threeFingerTap].contains(kind)
      default: touches > 0
      }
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
      let touches = [NSNumber(value: UITouch.TouchType.indirectPointer.rawValue)]
      add(press, .pointerPress, touches: touches, on: view, cutShort: true)
    }

    /// A trackpad's or wheel's scroll on `view`, never a touch's drag, which goes to the Mac only while controlling.
    ///
    /// - Parameters:
    ///   - scroll: The scroll's pan.
    ///   - view: The view it goes on.
    func scroll(_ scroll: UIPanGestureRecognizer, on view: UIView) {
      add(scroll, .pointerScroll, touches: [], on: view, cutShort: true)
    }

    /// Turns the fingers' gestures on and off as control and how fingers point say, when either changed since they
    /// were last set. Either changing cuts short what the fingers have under way, holds them off until all lift and,
    /// while controlling with none down, makes their gestures anew.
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
        hold.switched(fingersDown: fingersDown)
        cutFingers()
        Self.cut(clicks)
        // One can be dead and look at rest with no finger seen lost, so control starts with none of the old ones.
        if controlling, !fingersDown {
          renew()
        }
      }
      for (gesture, _) in fingers {
        let on = GestureOrder.isOn(kind(of: gesture), controlling: controlling, mode: mode, sides: takesSides)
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
      GestureOrder.together(kind(of: gestureRecognizer), kind(of: other), controlling: controlling)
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
      // No finger is down as this one lands, so no hold stands: one left standing kept every gesture but the watch off.
      if asideAt != at, !fingersDown {
        hold.lifted()
      }
      if aside(touch) {
        let direct = touch.type == .direct
        if direct, hold.holdOff() {
          cutFingers()
        }
        if asideAt != at {
          asideAt = at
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
      return hold.takes(watches: watches)
    }

    // The primary button's press takes only the primary button's, so a secondary or middle click is the tap's alone.
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive event: UIEvent) -> Bool {
      guard kind(of: gestureRecognizer) == .pointerPress else {
        return true
      }
      return event.buttonMask.isEmpty || event.buttonMask == .primary
    }

    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
      switch kind(of: gestureRecognizer) {
      case .pointerScroll:
        let flags = (gestureRecognizer as? UIPanGestureRecognizer)?.modifierFlags.rawValue ?? 0
        let route = ScrollRoute(controlling: controlling, held: ModifierKeys.modifiers(flags))
        return route != .view && !beside(gestureRecognizer.location(in: gestureRecognizer.view))
      case .pinch:
        return gestureRecognizer.numberOfTouches == StageGesture.pinch.fingers
      case .edgeSwipe:
        guard let pan = gestureRecognizer as? UIPanGestureRecognizer else {
          return false
        }
        return edge(pan) != nil
      case .sideSwipe:
        guard let pan = gestureRecognizer as? UIPanGestureRecognizer else {
          return false
        }
        return atSide(pan)
      case .twoFingerScroll where !GestureOrder.twoFingersScroll(applied?.mode ?? .touch):
        guard let pan = gestureRecognizer as? UIPanGestureRecognizer else {
          return false
        }
        return fromRightEdge(pan)
      default:
        return true
      }
    }

    // Tells a finger's landing, unless the fingers' gestures hold off.
    private func tellLanding(_ touch: UITouch) {
      fingersTaken = false
      if !hold.holds {
        landed(touch)
      }
    }

    // Whether any finger is on the stage, as the watch counts them.
    private var fingersDown: Bool {
      watcher?.isEmpty == false
    }

    // iOS can stop telling of a finger and never say it lifted: the watch lets go of it, but UIKit's gestures keep it
    // and never begin again, so two and three fingers did nothing while the pointer, which follows the watch, still
    // moved. A pinch can be dead so and look at rest, so all of them are made anew, not only those that look stuck.
    // Fingers that were taken still hold theirs until they lift, which is no sign of it.
    private func renewIfNeeded() {
      guard !fingersDown, !fingersTaken else {
        return
      }
      let stuck = fingers.map(\.gesture)
        .filter { Self.isStuck(kind(of: $0), in: $0.state, touches: $0.numberOfTouches) }
      guard fingerLost || !stuck.isEmpty else {
        return
      }
      let names = stuck.map { String(describing: kind(of: $0)) }
        .joined(separator: " ")
      let why = "finger lost: \(fingerLost), stuck: \(names)"
      Log.stage.notice("The fingers' gestures made anew, \(why, privacy: .public)")
      renew()
    }

    // Makes each of the fingers' gestures anew, on if it was, with no finger on the stage. The old one is turned off
    // before it goes, which tells its action it was cancelled, so what it had under way ends on the Mac.
    private func renew() {
      fingerLost = false
      for index in fingers.indices {
        let (gesture, action) = fingers[index]
        guard let view = gesture.view else {
          continue
        }
        let kind = kind(of: gesture)
        let on = gesture.isEnabled
        gesture.isEnabled = false
        remove(gesture, from: view)
        let made = finger(kind, on: view, action: action)
        made.isEnabled = on
        fingers[index].gesture = made
      }
      renewed()
    }

    // Every finger's gesture under way is cut short, the pad's stroke told; each that was on stays on.
    private func cutFingers() {
      Self.cut(fingers.map(\.gesture))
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

    // A finger's gesture that does `kind`, made and put on `view`, its target.
    private func finger(_ kind: StageGesture, on view: UIView, action: Selector) -> UIGestureRecognizer {
      let gesture: UIGestureRecognizer
      let count = kind.fingers ?? 1
      switch kind {
      case .tap, .twoFingerTap, .threeFingerTap:
        let tap = UITapGestureRecognizer(target: view, action: action)
        tap.numberOfTouchesRequired = count
        gesture = tap
      case .doubleTap:
        // A tap, then a touch held from the moment it lands, however far it moves: a quick lift is the double tap,
        // and a drag the one-finger zoom.
        let second = UILongPressGestureRecognizer(target: view, action: action)
        second.numberOfTapsRequired = 1
        second.minimumPressDuration = .zero
        second.allowableMovement = .greatestFiniteMagnitude
        gesture = second
      case .hold, .twoFingerHold:
        let hold = UILongPressGestureRecognizer(target: view, action: action)
        hold.numberOfTouchesRequired = count
        hold.allowableMovement = StageGesture.holdSlack
        hold.minimumPressDuration = (kind == .hold ? StageGesture.touchHoldTime : StageGesture.holdTime) / .seconds(1)
        gesture = hold
      case .pinch:
        gesture = UIPinchGestureRecognizer(target: view, action: action)
      case .sideSwipe, .edgeSwipe, .slide, .pictureScroll, .picturePan, .twoFingerScroll, .threeFingerSwipe,
        .pointerDevice, .pointerPress, .pointerScroll, .watch, .swipeBack, .system:
        let pan = UIPanGestureRecognizer(target: view, action: action)
        pan.minimumNumberOfTouches = count
        pan.maximumNumberOfTouches = count
        gesture = pan
      }
      add(gesture, kind, touches: Self.fingerTouches, on: view, cutShort: true)
      return gesture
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

    // Undoes `add`: the gesture is off `view` and forgotten.
    private func remove(_ gesture: UIGestureRecognizer, from view: UIView) {
      view.removeGestureRecognizer(gesture)
      kinds[ObjectIdentifier(gesture)] = nil
      cut.removeAll { $0 === gesture }
    }
  }
#endif
