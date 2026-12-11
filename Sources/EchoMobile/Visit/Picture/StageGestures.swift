#if os(iOS)
  import EchoUI
  import UIKit

  /// The stage's gestures and their order. It makes each for what it does (``StageGesture``), taking a finger's touches
  /// alone for the fingers', a trackpad's or mouse's alone for theirs, the Pencil's alone for its, and scrolls alone
  /// for the scrolls; keeps them, turns the fingers' on and off as control and how fingers point say, and answers for
  /// every one as its delegate, in the order ``GestureOrder`` gives, the scroll view's pan included; any other gesture
  /// is the system's. The scrolls begin only while the person controls the Mac, the pinch only as two fingers and the
  /// edge swipe only from its band. A finger's landing is told once for each touch, and a let go cuts every one short.
  /// A finger that lands while the Pencil is down is a palm's, which none of them takes (``PalmRule``). The watch of
  /// every finger runs beside them all, as the system's do.
  @MainActor
  final class StageGestures: NSObject, UIGestureRecognizerDelegate {
    /// A finger's touches alone.
    static let fingerTouches = [NSNumber(value: UITouch.TouchType.direct.rawValue)]
    // A trackpad's or mouse's pointer alone.
    private static let pointerTouches = [NSNumber(value: UITouch.TouchType.indirectPointer.rawValue)]
    // The Pencil's alone.
    private static let pencilTouches = [NSNumber(value: UITouch.TouchType.pencil.rawValue)]

    /// Whether the person controls the Mac now, which the scrolls begin only while they do.
    var controlling: () -> Bool = { false }
    /// Where the Mac's pointer goes for a swipe in from an edge, as its pan would begin; nil outside the bands.
    var edge: (UIPanGestureRecognizer) -> CGPoint? = { _ in nil }
    /// A finger landed: told once for each touch.
    var landed: (UITouch) -> Void = { _ in }
    /// The one-finger hold took a touch: its first, where its ring shows, or another, which ends it.
    var holdTouched: (UITouch, _ first: Bool) -> Void = { _, _ in }
    /// Whether a finger landing now is taken, as the Pencil is down or not.
    var palm = PalmRule()

    // Each gesture the stage made, or knows, by what it does.
    private var kinds: [ObjectIdentifier: StageGesture] = [:]
    // The gestures a let go cuts short.
    private var cut: [UIGestureRecognizer] = []
    // The fingers' gestures, on only as control and the mode say.
    private var fingers: [UIGestureRecognizer] = []
    // The trackpad's and wheel's scrolls, which are the Mac's while the person controls it.
    private var scrolls: Set<ObjectIdentifier> = []
    // The primary button's press, held from down to up, which takes no other button's.
    private weak var primaryPress: UIGestureRecognizer?
    // When the last finger landed, on the touches' clock.
    private var landing: Duration?

    /// What a gesture does: one the stage made or knows, else the system's.
    ///
    /// - Returns: What it does.
    func kind(of gesture: UIGestureRecognizer) -> StageGesture {
      kinds[ObjectIdentifier(gesture)] ?? .system
    }

    /// The scroll view's own pan, which the stage's gestures are ordered against.
    func know(picturePan pan: UIGestureRecognizer) {
      kinds[ObjectIdentifier(pan)] = .pictureScroll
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
      case .hold, .twoFingerHold:
        let hold = UILongPressGestureRecognizer(target: target, action: action)
        hold.numberOfTouchesRequired = count
        hold.minimumPressDuration = StageGesture.holdTime / .seconds(1)
        hold.allowableMovement = StageGesture.holdSlack
        gesture = hold
      case .pinch:
        gesture = UIPinchGestureRecognizer(target: target, action: action)
      case .edgeSwipe, .pointerMove, .pictureScroll, .twoFingerScroll, .threeFingerSwipe, .pointerDevice, .system:
        let pan = UIPanGestureRecognizer(target: target, action: action)
        pan.minimumNumberOfTouches = count
        pan.maximumNumberOfTouches = count
        gesture = pan
      }
      add(gesture, kind, touches: Self.fingerTouches, on: view, cutShort: true)
      fingers.append(gesture)
    }

    /// A trackpad's or mouse's gesture on `view`, which a let go cuts short when `cutShort`.
    ///
    /// - Parameters:
    ///   - gesture: The gesture.
    ///   - view: The view it goes on.
    ///   - cutShort: Whether a let go cuts it short.
    func pointer(_ gesture: UIGestureRecognizer, on view: UIView, cutShort: Bool) {
      add(gesture, .pointerDevice, touches: Self.pointerTouches, on: view, cutShort: cutShort)
    }

    /// One of the Pencil's gestures on `view`, which a let go cuts short when `cutShort`. It runs beside every other,
    /// as a trackpad's does: no other takes the Pencil's touches.
    ///
    /// - Parameters:
    ///   - gesture: The gesture.
    ///   - view: The view it goes on.
    ///   - cutShort: Whether a let go cuts it short.
    func pencil(_ gesture: UIGestureRecognizer, on view: UIView, cutShort: Bool) {
      add(gesture, .pointerDevice, touches: Self.pencilTouches, on: view, cutShort: cutShort)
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

    /// Turns the fingers' gestures on and off as control and how fingers point say.
    ///
    /// - Parameters:
    ///   - mode: How fingers point.
    ///   - controlling: Whether the person controls the Mac.
    func apply(_ mode: TouchMode, controlling: Bool) {
      for gesture in fingers {
        let on = GestureOrder.isOn(kind(of: gesture), controlling: controlling, mode: mode)
        if gesture.isEnabled != on {
          gesture.isEnabled = on
        }
      }
    }

    /// Every gesture under way is cut short; each that was on stays on.
    func cutShort() {
      for gesture in cut where gesture.isEnabled {
        gesture.isEnabled = false
        gesture.isEnabled = true
      }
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
      GestureOrder.waits(kind(of: gestureRecognizer), for: kind(of: other))
    }

    // The scroll view's pan is its own delegate's, so the edge swipe says the pan waits for it.
    func gestureRecognizer(
      _ gestureRecognizer: UIGestureRecognizer,
      shouldBeRequiredToFailBy other: UIGestureRecognizer
    ) -> Bool {
      GestureOrder.waits(kind(of: other), for: kind(of: gestureRecognizer))
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
      guard touch.type == .direct else {
        return true
      }
      guard palm.takesFinger else {
        return false
      }
      let at = Duration.seconds(touch.timestamp)
      if landing != at {
        landing = at
        landed(touch)
      }
      if kind(of: gestureRecognizer) == .hold {
        holdTouched(touch, gestureRecognizer.numberOfTouches == .zero)
      }
      return true
    }

    // The primary button's press takes only the primary button's, so a secondary or middle click is the tap's alone.
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive event: UIEvent) -> Bool {
      guard gestureRecognizer === primaryPress else {
        return true
      }
      return event.buttonMask.isEmpty || event.buttonMask == .primary
    }

    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
      if scrolls.contains(ObjectIdentifier(gestureRecognizer)) {
        return controlling()
      }
      switch kind(of: gestureRecognizer) {
      case .pinch:
        return gestureRecognizer.numberOfTouches == StageGesture.pinch.fingers
      case .edgeSwipe:
        guard let pan = gestureRecognizer as? UIPanGestureRecognizer else {
          return false
        }
        return edge(pan) != nil
      default:
        return true
      }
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
