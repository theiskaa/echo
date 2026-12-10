#if os(iOS)
  import EchoFront
  import EchoUI
  import EchoWire
  import UIKit

  /// The stage the picture shows on, laid out as ``StageLayout`` says from its pane (``StagePane``): it hosts the
  /// pane's layer, which outlives it, and tells the pane the size it draws the picture at as it lays out. At 100% it
  /// scrolls from the picture's top left, where the Mac's menu bar is, or, after a pinch, from where the pinch was;
  /// while the person controls the Mac there it doesn't scroll itself, as the scrolls are the Mac's, and the pointer
  /// resting near an edge glides it instead. It lays out again as the pane's shape or scale changes and as it moves to
  /// another screen, whose scale may differ. While the keys row covers its foot at 100%, the picture scrolls clear of
  /// it and the pointer under it glides the picture. It takes the keys while a visit on it could be controlled, and
  /// hands its presses, the pointer's clicks and scrolls to the pane's input (``StageInput``), telling the pane where
  /// it clicked, the place the picture keeps clear of the row at Fit. Fingers on it point as the input's mode says,
  /// tapping where they land or moving the pointer it draws over the picture in the Mac's own shape, and make the Mac
  /// trackpad's gestures, each gesture in its order (``GestureOrder``). To VoiceOver it is one element: the Mac's
  /// screen, valued by where the visit stands, which takes touches directly.
  final class StageView: UIView {
    /// Where the visit's picture shows; the stage is empty once it is gone.
    private(set) weak var pane: StagePane?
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
    /// How much of the stage's foot the keys row covers, while it shows.
    private(set) var cover: CGFloat = 0
    /// How much of the stage's top the bar covers, as the picture rises under it at Fit.
    private(set) var coverTop: CGFloat = 0
    /// Each of the stage's gestures by what it does, which ``GestureOrder`` orders: the scroll view's pan and the
    /// fingers' gestures; any other, as a trackpad's or mouse's, runs beside them.
    var kinds: [ObjectIdentifier: StageGesture] = [:]
    /// The fingers' gestures, on only as control and the mode say.
    var fingerGestures: [UIGestureRecognizer] = []
    /// What fingers on the stage have under way.
    var fingers = StageFingers()
    /// The pointer Trackpad mode draws over the picture, in the Mac's pointer's shape.
    let cursorLayer = CALayer()
    /// The shape the drawn pointer is in.
    var cursorShape: PointerShape?
    /// The system's magnifier over a hold, while it shows.
    var loupe: UITextLoupeSession?
    /// Whether the person asked for less motion, so a tap's ring only fades.
    var reduceMotion = false
    // Whether the cover changed since the stage last laid out, so the part shown at 100% is kept inside the picture.
    private var coverChanged = false
    /// The stage's own gestures, which a let go cuts short.
    var gestures: [UIGestureRecognizer] = []
    /// The press of the primary button, held from down to up: it takes no other button's press.
    var primaryPress: UIGestureRecognizer?
    /// The scrolls that are the Mac's while controlling: a trackpad's two fingers and a mouse wheel.
    var scrollGestures: [UIGestureRecognizer] = []
    // What it last laid out for, so a change lays it out again.
    private var shown: (scale: ViewerScale, shape: CGSize?)?
    // Whether the next layout scrolls to the picture's top left, or to the pinch's anchor, as it does once 100% or a
    // new display begins.
    private var opensAtTopLeft = false

    /// Creates the stage over its pane.
    ///
    /// - Parameter pane: Where the visit's picture shows; the stage is empty once it is gone.
    init(pane: StagePane?) {
      self.pane = pane
      super.init(frame: .zero)
      scroller.contentInsetAdjustmentBehavior = .never
      scroller.panGestureRecognizer.allowedScrollTypesMask = .all
      scroller.clipsToBounds = true
      scroller.layer.cornerCurve = .continuous
      if let picture = pane?.metalLayer {
        picture.cornerCurve = .continuous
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
      addCursor()
      follow(pane?.input)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
      nil
    }

    isolated deinit {
      coaster.stop()
      glider.stop()
      pane?.input.unfollow(for: self)
    }

    /// Reads the pane again: a new scale or shape lays the stage out afresh, VoiceOver reads the visit as it stands,
    /// and the stage takes the keys again if something else took them meanwhile.
    func update() {
      guard let pane else {
        return
      }
      if shown?.scale != pane.scale || shown?.shape != pane.shape {
        shown = (pane.scale, pane.shape)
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
      lookCursor(pane.pointerShape)
      point(pane.input.touchMode)
      accessibilityLabel = pane.chrome?.screenLabel
      accessibilityValue = pane.chrome?.status
      takeKeys(pane.input.takesKeys)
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
      setNeedsLayout()
    }

    override func layoutSubviews() {
      super.layoutSubviews()
      guard let pane else {
        return
      }
      scroller.frame = bounds
      let nativeScale = window?.windowScene?.screen.nativeScale ?? traitCollection.displayScale
      let layout = StageLayout(room: bounds.size, scale: pane.scale, display: pane.shape, nativeScale: nativeScale)
      self.layout = layout
      let picture = pane.metalLayer
      // The layer follows the stage at once, without the implicit animation a sublayer's changes get.
      CATransaction.begin()
      CATransaction.setDisableActions(true)
      canvas.frame = CGRect(origin: .zero, size: layout.size)
      picture.frame = canvas.bounds
      picture.contentsScale = nativeScale
      picture.drawableSize = layout.pixels
      picture.cornerRadius = layout.roundsPicture ? MainLayout.screenRadius : .zero
      picture.masksToBounds = layout.roundsPicture
      scroller.layer.cornerRadius = layout.roundsPicture ? .zero : MainLayout.screenRadius
      CATransaction.commit()
      scroller.contentSize = layout.size
      let margin = layout.margin
      // At 100% the Mac's bottom can be scrolled up above the keys row; at Fit the card rises instead.
      let covered = layout.roundsPicture ? .zero : cover
      scroller.contentInset = UIEdgeInsets(
        top: margin.height,
        left: margin.width,
        bottom: margin.height + covered,
        right: margin.width
      )
      scrollsItself()
      // As the row goes at 100%, the part shown comes back inside the picture rather than leaving a band past its foot.
      if coverChanged, !layout.roundsPicture {
        scroller.contentOffset = layout.offset(scroller.contentOffset, room: uncovered.size)
      }
      coverChanged = false
      if opensAtTopLeft, !layout.roundsPicture {
        opensAtTopLeft = false
        scroller.contentOffset = opening(layout)
        anchor = nil
      }
      pane.resize(layout.pixels)
    }

    /// Whether the scroll view scrolls by itself: at 100%, but while the person controls the Mac, whose own scrolls
    /// the pointer's and two fingers' are then, only to one finger in Touch mode. While controlling it takes a finger
    /// alone, so a trackpad's or wheel's scroll goes to the Mac.
    func scrollsItself() {
      let actual = pane.map { StageRules.atActualSize($0.scale, shape: $0.shape) } ?? false
      let controlling = pane?.input.controlling == true
      let mode = pane?.input.touchMode ?? .touch
      scroller.isScrollEnabled = StageRules.scrollsItself(actual: actual, controlling: controlling, mode: mode)
      let pan = scroller.panGestureRecognizer
      pan.allowedScrollTypesMask = controlling ? [] : .all
      pan.allowedTouchTypes = controlling ? Self.fingers : Self.anyTouch
      pan.maximumNumberOfTouches = controlling ? 1 : .max
    }

    /// A finger's touches alone.
    static let fingers = [NSNumber(value: UITouch.TouchType.direct.rawValue)]
    // Every kind of touch, as a scroll view's pan takes them unless told.
    private static let anyTouch = [UITouch.TouchType.direct, .indirect, .pencil, .indirectPointer]
      .map { NSNumber(value: $0.rawValue) }

    /// The part of the picture shown, on the stage: none of it under the keys row.
    var shownRect: CGRect {
      convert(canvas.bounds, from: canvas)
        .intersection(uncovered)
    }

    /// The stage less what the keys row covers at its foot and the bar at its top.
    var uncovered: CGRect {
      let height = max(.zero, bounds.height - cover - coverTop)
      return CGRect(x: bounds.minX, y: bounds.minY + coverTop, width: bounds.width, height: height)
    }

    // Where 100% opens: with the point a pinch was over still under it, else at the picture's top left.
    private func opening(_ layout: StageLayout) -> CGPoint {
      guard let anchor else {
        return CGPoint(x: -layout.margin.width, y: -layout.margin.height)
      }
      let size = layout.size
      let wanted = CGPoint(x: anchor.share.x * size.width - anchor.at.x, y: anchor.share.y * size.height - anchor.at.y)
      return layout.offset(wanted, room: bounds.size)
    }

    // The input's changes the stage follows: control starting or stopping, the keys taken or not, and a let go, which
    // cuts short what the stage has under way.
    private func follow(_ input: StageInput?) {
      let follower = StageFollower(
        controlChanged: { [weak self] _ in
          self?.scrollsItself()
          self?.point(self?.pane?.input.touchMode ?? .touch)
        },
        keysChanged: { [weak self] in self?.takeKeys($0) },
        letGo: { [weak self] in self?.stopAll() }
      )
      input?.follow(for: self, follower)
    }

    @objc private func keyChanged() {
      pane?.input.keyChanged(window?.isKeyWindow == true)
    }
  }
#endif
