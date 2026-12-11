#if os(iOS)
  import EchoFront
  import EchoUI
  import EchoWire
  import UIKit

  /// The stage the picture shows on, laid out as ``StageLayout`` says from its pane (``StagePane``), whose layer
  /// outlives it. It spans the picture card's room, the picture standing where the card is in it: in Trackpad mode
  /// while the person controls the Mac a finger anywhere in the room points as on the picture, and otherwise only what
  /// lands on the picture acts. While the person controls the Mac at 100% it doesn't scroll itself, as the scrolls are
  /// the Mac's, and the pointer resting near an edge glides it instead. While they control the Mac the system's back
  /// swipe is off, so a finger from the left edge goes to the Mac; the bar's back button still goes back. To VoiceOver
  /// it is one element: the Mac's screen, valued by where the visit stands, which takes touches directly.
  final class StageView: StageResponder {
    /// The text input the on-screen keyboard types into, which stands beside the stage, at the place the person works.
    let typer: StageTyping
    /// The scroll view the picture scrolls in at 100%.
    let scroller = UIScrollView()
    /// The picture's own view, the size of the picture, whose points are the picture's.
    let canvas = UIView()
    /// The refreshes that step a coast after a scroll's lift.
    let coaster = StageTicker()
    /// The refreshes that step a glide.
    let glider = StageTicker()
    /// Where the picture's point under a pinch lands as 100% begins: the point as a share of the picture, and where on
    /// the stage it was.
    var anchor: (share: CGPoint, at: CGPoint)?
    /// Where the pointer is on the stage, hovering or dragging, while it is.
    var pointerAt: CGPoint?
    /// The stage as it was last laid out.
    private(set) var layout: StageLayout?
    /// How the picture glides while the pointer rests near an edge at 100%.
    var gliding = EdgeGlide()
    /// The button the pointer's press holds, while one does.
    var heldButton: UInt8?
    /// Whether a change of who takes the keys waits for the main actor's next turn.
    var keysAsked = false
    /// How much of the stage's foot the keys row or a keyboard covers.
    private(set) var cover: CGFloat = 0
    // How much of the stage's top the bar covers, as the picture rises under it at Fit.
    private var coverTop: CGFloat = 0
    /// The stage's gestures and their order.
    let gestures = StageGestures()
    /// What the stage draws over the picture for fingers.
    private(set) lazy var marks = StageMarks(over: self, canvas: canvas)
    /// The light tap one finger's hold gives as its button goes down, made ready as a finger lands.
    private(set) lazy var pressFeel = UIImpactFeedbackGenerator(style: .light, view: self)
    /// What fingers on the stage have under way.
    var fingers = StageFingers()
    // Where the picture stands on the stage, as its card is in the room; the whole stage until the card says.
    private var pictureFrame: CGRect?
    // Whether the cover changed since the stage last laid out, so the part shown at 100% is kept inside the picture.
    private var coverChanged = false
    // What it last laid out for, so a change lays it out again.
    private var shown: (scale: ViewerScale, shape: CGSize?, points: CGSize?)?
    // Whether the next layout scrolls to the picture's top left, or to the pinch's anchor, as it does once 100% or a
    // new display begins.
    private var opensAtTopLeft = false
    // How fingers point and whether the person controls the Mac, as the gestures were last set for them.
    private var applied: (mode: TouchMode, controlling: Bool)?
    // The navigations whose back swipes the stage turned off while the person controls the Mac, held weakly.
    private let swipesOff = NSHashTable<UINavigationController>.weakObjects()

    /// Creates the stage over its pane.
    ///
    /// - Parameter pane: Where the visit's picture shows; the stage is empty once it is gone.
    override init(pane: StagePane?) {
      typer = StageTyping(pane: pane)
      super.init(pane: pane)
      scroller.contentInsetAdjustmentBehavior = .never
      scroller.panGestureRecognizer.allowedScrollTypesMask = .all
      // The stage, not the Metal layer, rounds the picture's corner, at Fit and at 100%, so the picture has the card's
      // shape however it lies in the stage.
      scroller.clipsToBounds = true
      scroller.layer.cornerRadius = MainLayout.screenRadius
      scroller.layer.cornerCurve = .continuous
      if let picture = pane?.metalLayer {
        canvas.layer.addSublayer(picture)
      }
      scroller.addSubview(canvas)
      addSubview(scroller)
      // Every finger on the picture reaches the stage, whichever of its views it lands on.
      isMultipleTouchEnabled = true
      scroller.isMultipleTouchEnabled = true
      canvas.isMultipleTouchEnabled = true
      isAccessibilityElement = true
      accessibilityTraits = .allowsDirectInteraction
      registerForTraitChanges([UITraitDisplayScale.self]) { (view: StageView, _) in
        view.setNeedsLayout()
      }
      coaster.tick = { [weak self] in
        self?.coast($0)
      }
      glider.tick = { [weak self] in
        self?.glide($0)
      }
      addPointer()
      addScrolls()
      addFingers()
      addPencil()
      gestures.controlling = { [weak self] in
        self?.pane?.input.controlling == true
      }
      gestures.beside = { [weak self] in
        self?.onPicture($0) == false
      }
      marks.look(pane?.pointerShape ?? .arrow)
      pane?.shapes = { [weak self] in
        self?.marks.look($0)
      }
      follow(pane?.input)
    }

    isolated deinit {
      coaster.stop()
      glider.stop()
      Self.backSwipes(of: swipesOff.allObjects, on: true)
      pane?.input.unfollow(for: self)
    }

    /// Reads the pane again: a new scale or shape lays the stage out afresh, and VoiceOver reads the visit as it
    /// stands. Who takes the keys never changes here, inside SwiftUI's update (``askForKeys()``).
    func update() {
      guard let pane else {
        return
      }
      if shown?.scale != pane.scale || shown?.shape != pane.shape || shown?.points != pane.points {
        shown = (pane.scale, pane.shape, pane.points)
        opensAtTopLeft = pane.scale == .actual
        if pane.scale == .fit {
          anchor = nil
        }
        setNeedsLayout()
      }
      let covered = pane.covered
      if covered.bottom != cover || covered.top != coverTop {
        cover = covered.bottom
        coverTop = covered.top
        coverChanged = true
        setNeedsLayout()
      }
      apply(pane.input.touchMode)
      accessibilityLabel = pane.chrome?.screenLabel
      accessibilityValue = pane.chrome?.status
      typer.accessibilityLabel = pane.chrome.map { MobileWords.typingTo($0.name) }
      placeTyper()
    }

    /// Stands the picture where its card is on the stage: at once, or with the card as it moves when told inside its
    /// move.
    ///
    /// - Parameter frame: Where, on the stage; nil for the whole stage.
    func stand(at frame: CGRect?) {
      guard frame != pictureFrame else {
        return
      }
      pictureFrame = frame
      setNeedsLayout()
      layoutIfNeeded()
    }

    /// Whether a point of the stage is on the picture, rather than in the room around it.
    ///
    /// - Parameter point: The point, on the stage.
    /// - Returns: Whether it is.
    func onPicture(_ point: CGPoint) -> Bool {
      scroller.frame.contains(point)
    }

    /// Stands the text input the on-screen keyboard types into at the place the person works on the picture, so the
    /// keyboard's own marks, as an input method's candidates, show by the Mac's field; at the picture's foot without
    /// one.
    private func placeTyper() {
      guard let holder = typer.superview else {
        return
      }
      let share = pane?.place ?? Self.noPlace
      let size = canvas.bounds.size
      let point = canvas.convert(CGPoint(x: share.x * size.width, y: share.y * size.height), to: holder)
      let caret = MainLayout.typingCaret
      typer.frame = CGRect(origin: CGPoint(x: point.x, y: point.y - caret.height / 2), size: caret)
    }

    override func didMoveToWindow() {
      super.didMoveToWindow()
      let center = NotificationCenter.default
      center.removeObserver(self, name: UIWindow.didBecomeKeyNotification, object: nil)
      center.removeObserver(self, name: UIWindow.didResignKeyNotification, object: nil)
      if let window {
        center.addObserver(
          self,
          selector: #selector(keyChanged),
          name: UIWindow.didBecomeKeyNotification,
          object: window
        )
        center.addObserver(
          self,
          selector: #selector(keyChanged),
          name: UIWindow.didResignKeyNotification,
          object: window
        )
      }
      keyChanged()
      backSwipes()
      setNeedsLayout()
    }

    override func layoutSubviews() {
      super.layoutSubviews()
      guard let pane else {
        return
      }
      scroller.frame = pictureFrame ?? bounds
      let nativeScale = window?.windowScene?.screen.nativeScale ?? traitCollection.displayScale
      let layout = StageLayout(
        room: scroller.bounds.size,
        scale: pane.scale,
        display: pane.shape,
        points: pane.points,
        nativeScale: nativeScale
      )
      self.layout = layout
      let picture = pane.metalLayer
      // The layer follows the stage at once, without the implicit animation a sublayer's changes get.
      CATransaction.begin()
      CATransaction.setDisableActions(true)
      canvas.frame = CGRect(origin: .zero, size: layout.size)
      picture.frame = canvas.bounds
      picture.contentsScale = nativeScale
      picture.drawableSize = layout.pixels
      CATransaction.commit()
      scroller.contentSize = layout.size
      let margin = layout.margin
      // At 100% the Mac's bottom can be scrolled up above the keys row; at Fit the row covers none of the picture,
      // and the card rises clear of a keyboard instead.
      let covered = layout.fits ? .zero : cover
      scroller.contentInset = UIEdgeInsets(
        top: margin.height,
        left: margin.width,
        bottom: margin.height + covered,
        right: margin.width
      )
      scrollsItself()
      // As the row goes at 100%, the part shown comes back inside the picture rather than leaving a band past its foot.
      if coverChanged, !layout.fits {
        scroller.contentOffset = layout.offset(scroller.contentOffset, room: uncovered.size)
      }
      coverChanged = false
      if opensAtTopLeft, !layout.fits {
        opensAtTopLeft = false
        scroller.contentOffset = opening(layout)
        anchor = nil
      }
      placeTyper()
      pane.resize(layout.viewport, window: window?.bounds.size ?? .zero)
    }

    /// Whether the scroll view scrolls by itself: at 100%, but while the person controls the Mac, whose own scrolls
    /// the pointer's and two fingers' are then, only to one finger in Touch mode, and not while the Pencil is down.
    /// While controlling it takes a finger alone, so a trackpad's or wheel's scroll goes to the Mac.
    func scrollsItself() {
      let actual = pane.map { StageRules.atActualSize($0.scale, shape: $0.shape) } ?? false
      let controlling = pane?.input.controlling == true
      let mode = pane?.input.touchMode ?? .touch
      scroller.isScrollEnabled = StageRules.scrollsItself(
        actual: actual,
        controlling: controlling,
        mode: mode,
        pencilDown: gestures.pencilDown
      )
      let pan = scroller.panGestureRecognizer
      pan.allowedScrollTypesMask = controlling ? [] : .all
      pan.allowedTouchTypes = controlling ? StageGestures.fingerTouches : Self.anyTouch
      pan.maximumNumberOfTouches = controlling ? 1 : .max
    }

    // Where the keyboard's marks stand before the person worked anywhere on the picture, as a share of it: the middle
    // of its foot.
    private static let noPlace = CGPoint(x: 0.5, y: 1)

    // Every kind of touch, as a scroll view's pan takes them unless told.
    private static let anyTouch = [UITouch.TouchType.direct, .indirect, .pencil, .indirectPointer]
      .map { NSNumber(value: $0.rawValue) }

    /// The part of the picture shown, on the stage: none of it under the keys row.
    var shownRect: CGRect {
      convert(canvas.bounds, from: canvas)
        .intersection(uncovered)
    }

    /// Where the picture's view stands on the stage, less what the keys row or a keyboard covers at its foot and the
    /// bar at its top.
    var uncovered: CGRect {
      let picture = scroller.frame
      let height = max(.zero, picture.height - cover - coverTop)
      return CGRect(x: picture.minX, y: picture.minY + coverTop, width: picture.width, height: height)
    }

    // Where 100% opens: with the point a pinch was over still under it, else at the picture's top left.
    private func opening(_ layout: StageLayout) -> CGPoint {
      guard let anchor else {
        return CGPoint(x: -layout.margin.width, y: -layout.margin.height)
      }
      let size = layout.size
      let at = CGPoint(x: anchor.at.x - scroller.frame.minX, y: anchor.at.y - scroller.frame.minY)
      let wanted = CGPoint(x: anchor.share.x * size.width - at.x, y: anchor.share.y * size.height - at.y)
      return layout.offset(wanted, room: scroller.bounds.size)
    }

    // The input's changes the stage follows: control starting or stopping, the keys taken or not, the on-screen
    // keyboard asked for or not, and a let go, which cuts short what the stage has under way.
    private func follow(_ input: StageInput?) {
      let follower = StageFollower(
        controlChanged: { [weak self] _ in
          self?.apply(self?.pane?.input.touchMode ?? .touch)
        },
        keysChanged: { [weak self] in self?.askForKeys() },
        letGo: { [weak self] in self?.stopAll() },
        typedChanged: { [weak self] in
          // Unstructured: the keyboard is told once the call it may be in has returned, never inside it; it reads the
          // text as it stands then.
          Task {
            self?.typer.reread()
          }
        }
      )
      input?.follow(for: self, follower)
    }

    // Everything the stage has under way stops: a press, a pinch or a finger's gesture in progress is cut short, a
    // coast or glide ends, the loupe goes and the drawn pointer hides.
    private func stopAll() {
      gestures.cutShort()
      heldButton = nil
      coaster.stop()
      glider.stop()
      gliding = EdgeGlide()
      marks.hideLoupe()
      fingers = StageFingers()
      marks.showPointer(at: nil)
    }

    // The fingers' gestures and the scroll view as fingers point and control stands, set again only as either changes;
    // the drawn pointer goes in Touch mode and while watching.
    private func apply(_ mode: TouchMode) {
      let controlling = pane?.input.controlling == true
      guard applied?.mode != mode || applied?.controlling != controlling else {
        return
      }
      applied = (mode, controlling)
      gestures.apply(mode, controlling: controlling)
      if mode == .touch || !controlling {
        marks.showPointer(at: nil)
      }
      scrollsItself()
      backSwipes()
    }

    // The back swipes of every navigation the stage is in off while the person controls the Mac on a stage in a
    // window, so a pan or an edge reach from the left is the Mac's: one column wide the split view may nest one in
    // another. On again as control stops, the visit ends or the stage leaves the window.
    private func backSwipes() {
      let controlling = window != nil && pane?.input.controlling == true
      let navigations = controlling ? self.navigations : []
      guard Set(navigations) != Set(swipesOff.allObjects) else {
        return
      }
      Self.backSwipes(of: swipesOff.allObjects, on: true)
      swipesOff.removeAllObjects()
      Self.backSwipes(of: navigations, on: false)
      for navigation in navigations {
        swipesOff.add(navigation)
      }
    }

    // Every navigation the stage is in, nearest first, as its responders go up to the window.
    private var navigations: [UINavigationController] {
      sequence(first: self as UIResponder) { $0.next }
        .compactMap { $0 as? UINavigationController }
    }

    private static func backSwipes(of navigations: [UINavigationController], on: Bool) {
      for navigation in navigations {
        navigation.interactivePopGestureRecognizer?.isEnabled = on
        navigation.interactiveContentPopGestureRecognizer?.isEnabled = on
      }
    }

    @objc private func keyChanged() {
      pane?.input.keyChanged(window?.isKeyWindow == true)
      askForKeys()
    }
  }
#endif
