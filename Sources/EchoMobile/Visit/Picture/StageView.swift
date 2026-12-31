#if os(iOS)
  import EchoFront
  import EchoUI
  import EchoWire
  import UIKit
  import os

  /// The stage the picture shows on, laid out as ``StageLayout`` says from its pane (``StagePane``), whose layer
  /// outlives it. It spans the picture card's room, the picture standing where the card is in it: in Trackpad mode
  /// while the person controls the Mac a finger anywhere in the room points as on the picture, and otherwise only what
  /// lands on the picture acts. While the person controls a zoomed Mac it doesn't scroll itself, as the scrolls are the
  /// Mac's, and the pointer resting near an edge glides it instead. While they control the Mac, and while the picture
  /// pans past Fit, a finger goes back a page only from the window's left edge (``SwipeBackGuard``). To VoiceOver it is
  /// one element: the Mac's screen, valued by where the visit stands, which takes touches directly, while the person
  /// controls the Mac only once they double-tap it.
  final class StageView: StageResponder {
    /// The text input the on-screen keyboard types into, which stands beside the stage, at the place the person works.
    let typer: StageTyping
    /// The scroll view the picture scrolls in while zoomed.
    let scroller = PictureScroller()
    /// The picture's own view, the size of the picture, whose points are the picture's.
    let canvas = UIView()
    /// The control ring round what shows of the picture.
    let ring = StageRing()
    /// The picture's card round what shows of the picture: its face and shadow under it, its edge over it.
    let card = StageCard()
    /// The zoom hint, under the bar while the person moves the view by hand.
    let hint = StageZoomHint()
    /// The map of the display in the corner of what shows of the picture, while zoomed past Fit and the view moves.
    let map = StageZoomMap()
    /// Show Map and Back to Last Click, on the pad or in the map's place while Echo's keyboard is up.
    let mapButtons = StageMapButtons()
    /// When the zoom hint shows.
    var hintRule = ZoomHint()
    /// The wait before the zoom hint goes, while it shows.
    var hintTimer: Task<Void, Never>?
    /// When the map shows while Echo's keyboard is down.
    var mapRule = ZoomHint(hold: ZoomMap.hold)
    /// The wait before the map goes, while it shows so.
    var mapTimer: Task<Void, Never>?
    /// The refreshes that step the view kept on the caret.
    let followTicks = StageTicker(rates: StageTicker.top)
    /// The view's move to keep the caret in sight, while one is under way, and the refresh it last stepped on.
    var following: (spring: FollowSpring, last: CFTimeInterval?)?
    /// The caret the view was last asked to keep in sight, as shares of the display, which says where the next went.
    var keptCaret: CGRect?
    /// The refreshes that step a coast after a scroll's lift.
    let coaster = StageTicker()
    /// The refreshes that step a glide.
    let glider = StageTicker()
    /// The zoom under way: one that fingers or a trackpad move, or its settle once let go or asked for, stepped each
    /// refresh, which a finger landing stops where it is.
    var zooming = StageZoom.idle
    /// Whether the room the picture shows in changed with no zoom under way, so the caret followed is looked at again
    /// once the stage has laid out in it.
    var roomMoved = false
    /// Where a double tap's second touch landed, and whether it has moved past the tap's slack, while it is down.
    var secondTouch: (at: CGPoint, moved: Bool)?
    /// How far a scroll with ⌘ has zoomed since it began, as a pinch's spread.
    var scrollSpread: CGFloat = 1
    /// The screen's refreshes while a zoom is under way, at the display's top rate, which its settle steps on.
    let zoomFrames = StageTicker(rates: StageTicker.top, counts: true)
    /// Whether a scroll under way zooms the picture, as it began with ⌘ while watching, to its end whatever control
    /// does meanwhile.
    var scrollZooms = false
    /// The trackpad's scroll's movement between its readings, from its whole translation.
    var scrollTravel = PanTravel()
    /// The zoom's moves as a trace marks them, from its start to its let go.
    var zoomMark: OSSignpostIntervalState?
    /// When a zoom plays its light tap as it moves.
    var tick = ZoomTick()
    /// Which way Trackpad mode's pointer last pushed the view, across and down, by sign, since its finger landed.
    var pushed = CGPoint.zero
    /// How Trackpad mode's pointer pushes the view.
    var pointerPush = PointerPush()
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
    /// How much of the picture's foot a keyboard, or the strip of typed text, covers.
    private(set) var cover: CGFloat = 0
    /// How much of the stage's top the bar covers, as the picture rises under it at Fit.
    private(set) var coverTop: CGFloat = 0
    // Where the pane last said the picture stands, and at which zoom (``StagePane/standing``).
    private var standing: CGRect?
    private var standingZoom = PictureZoom.fit
    /// The stage's gestures and their order.
    let gestures = StageGestures()
    /// What the stage draws over the picture for fingers.
    private(set) lazy var marks = StageMarks(over: self, canvas: canvas)
    /// As large as the stage and as round as the glass where the stage reaches it: it says how round its corners are.
    let corners = UIView()
    /// The way into full screen and out of it.
    let flight = StageFlight()
    /// What the pointer is on under one of them, in full screen.
    private(set) lazy var cornerCard = StageCornerCard(still: pane?.cornerStill)
    /// The part of the display the still on that card is of, once one is made; nil for all of it.
    var cornerPart: Region?
    /// The ring a Touch mode hold fills under the finger, and the word under it.
    let holdMark = StageHoldMark()
    /// What fingers on the stage have under way.
    var fingers = StageFingers()
    /// The watch of every finger on the stage.
    weak var fingerWatch: FingerWatch?
    /// The one wake the pad's stroke waits on, while it waits on one.
    var padWake: Task<Void, Never>?
    /// VoiceOver's ways to zoom, made once the visit's words are known.
    var zoomActions: [UIAccessibilityCustomAction] = []
    /// VoiceOver's ways to move the view while zoomed past Fit.
    private(set) lazy var moveActions = viewMoves()
    /// VoiceOver's Right Click at the pointer while the person controls the Mac.
    private(set) lazy var rightClickAction = UIAccessibilityCustomAction(name: MobileWords.rightClickAction) {
      [weak self] _ in
      self?.rightClickAtPointer() ?? false
    }
    /// VoiceOver's Start Drag at the pointer while the pad takes fingers and nothing is held.
    private(set) lazy var startDragAction = UIAccessibilityCustomAction(name: MobileWords.startDragAction) {
      [weak self] _ in
      self?.startDragAtPointer() ?? false
    }
    /// VoiceOver's Drop while the pad holds its button.
    private(set) lazy var dropAction = UIAccessibilityCustomAction(name: MobileWords.dropAction) { [weak self] _ in
      self?.dropAtPointer() ?? false
    }
    /// VoiceOver's Show Map, as its button shows it.
    private(set) lazy var showMapAction = UIAccessibilityCustomAction(name: MobileWords.showMap) { [weak self] _ in
      self?.mapButtons.showMap()
      return true
    }
    /// VoiceOver's Back to Last Click, as its button goes there.
    private(set) lazy var backToClickAction = UIAccessibilityCustomAction(name: MobileWords.backToClick) {
      [weak self] _ in
      self?.backToClick() ?? false
    }
    /// Where the picture stands on the stage, as its card is in the room; the whole stage until the card says.
    private(set) var pictureFrame: CGRect?
    // Where what covers the room's foot began as the pane was last read, which the pad's foot follows.
    private var padFoot: CGFloat?
    // Where the pad starts under a fold as the pane was last read; nil with none.
    private var padDesk: CGFloat?
    // What of the room beside a narrow picture stood before it then (``StagePane/lead``).
    private var lead = PictureRoom.centred
    // Whether the stats showed then, whose numbers the map's buttons on the pad keep clear of.
    private var padStats = false
    // Whether the cover changed since the stage last laid out, so the part shown at 100% is kept inside the picture.
    private var coverChanged = false
    // Whether another display showed since the stage last laid out, so it opens about the middle kept for it.
    private var reopens = false
    /// What it last laid out for, so a change lays it out again.
    var shown: (zoom: PictureZoom, shape: CGSize?, points: CGSize?)?
    // The size of the scroll view it last laid out in, so a turn keeps the middle of what shows.
    private var laidRoom = CGSize.zero
    /// Keeps iOS's swipe back while the page's bar is hidden.
    let swipeBackKeeper = SwipeBackKeeper()
    /// Holds off iPadOS's swipe that brings the list of Macs in, in full screen.
    let sidebarSwipeHold = SidebarSwipeHold()
    /// Leaves iOS's swipe back to the window's edge while a finger on the page is the Mac's or the picture's.
    weak var swipeBackGuard: SwipeBackGuard?

    /// Creates the stage over its pane.
    ///
    /// - Parameter pane: Where the visit's picture shows; the stage is empty once it is gone.
    override init(pane: StagePane?) {
      typer = StageTyping(pane: pane)
      super.init(pane: pane)
      scroller.contentInsetAdjustmentBehavior = .never
      scroller.panGestureRecognizer.allowedScrollTypesMask = .all
      // The scroll view only pans, and tells the stage as it does: the stage's own pinch zooms the picture, as it
      // alone can anchor at the pointer and let two fingers' scroll be told from a pinch.
      scroller.delegate = self
      // The stage, not the Metal layer, cuts the picture to the card's shape round what shows, at any zoom, so the
      // picture has the card's corner however it lies in the stage.
      scroller.clipsToBounds = true
      scroller.mask = card.clip
      if let picture = pane?.metalLayer {
        canvas.layer.addSublayer(picture)
      }
      pane?.stills.lie(in: canvas.layer)
      scroller.addSubview(canvas)
      corners.cornerConfiguration = .corners(radius: .containerConcentric())
      corners.isUserInteractionEnabled = false
      addSubview(corners)
      addSubview(card.ground)
      addSubview(scroller)
      addSubview(card.edge)
      addSubview(ring)
      addSubview(cornerCard)
      addSubview(holdMark)
      addSubview(hint)
      addSubview(map)
      addSubview(mapButtons)
      // Every finger on the picture reaches the stage, whichever of its views it lands on.
      isMultipleTouchEnabled = true
      scroller.isMultipleTouchEnabled = true
      canvas.isMultipleTouchEnabled = true
      isAccessibilityElement = true
      accessibilityTraits = .allowsDirectInteraction
      registerForTraitChanges([UITraitDisplayScale.self]) { (view: StageView, _) in
        view.setNeedsLayout()
      }
      // Another app beside Echo, as in Stage Manager or a window on a display, may become the one in front while the
      // stage's scene stays active and its window key: the scene's frontmost look says so, and is read again.
      registerForTraitChanges([UITraitActiveAppearance.self]) { (view: StageView, _) in
        view.keyChanged()
      }
      coaster.tick = { [weak self] in
        self?.coast($0)
      }
      glider.tick = { [weak self] in
        self?.glide($0)
      }
      zoomFrames.tick = { [weak self] in
        self?.stepZoom($0)
      }
      followTicks.tick = { [weak self] in
        self?.stepFollow($0)
      }
      addPointer()
      addScrolls()
      addFingers()
      addPencil()
      addDrops()
      gestures.beside = { [weak self] in
        self?.onPicture($0) == false
      }
      gestures.aside = { [weak self] touch in
        guard let self else {
          return false
        }
        let point = touch.location(in: self)
        return hint.reaches(point) || map.reaches(point) || mapButtons.reaches(point)
      }
      gestures.landedAside = { [weak self] in
        self?.pane?.input.controlTouched()
      }
      hint.tapped = { [weak self] in
        self?.zoom(to: .fit)
      }
      map.tapped = { [weak self] in
        self?.zoom(to: .fit)
      }
      mapButtons.showMap = { [weak self] in
        self?.pane?.mapAsked = true
        self?.refreshMap()
      }
      mapButtons.backToClick = { [weak self] in
        self?.backToClick()
      }
      map.dragged = { [weak self] place in
        guard let self, let shown = pane?.zoom, !jump(to: place) else {
          return
        }
        zoom(to: shown, middle: place)
      }
      map.lifted = { [weak self] in
        guard let self else {
          return
        }
        rests(at: scroller.contentOffset)
      }
      pane?.cornerStill.made = { [weak self] in
        self?.cornerPart = self?.pane?.region
        self?.cornerMoved()
      }
      marks.pointerMoved = { [weak self] in
        self?.pointerMoved(to: $0)
      }
      marks.look(pane?.pointerShape ?? .arrow)
      pane?.stage = ShowingStage(
        placed: { [weak self] in self?.placeLayer() },
        spans: { [weak self] in self?.spans($0) ?? .zero },
        switched: { [weak self] in
          self?.switched() ?? false
        },
        zoom: { [weak self] zoom, middle, mover in
          self?.zoom(to: zoom, middle: middle, by: mover) ?? .noStage
        },
        onGlass: { [weak self] in self?.onGlass($0) },
        roomOnGlass: { [weak self] in self?.window == nil ? nil : self?.convert($0, to: nil) },
        fills: { [weak self] in self?.flies(filling: $0) },
        rested: { [weak self] in
          if self?.scroller.isDragging == true || self?.map.dragging == true || self?.pushed != .zero {
            self?.fingerRests()
          }
        },
        followCaret: { [weak self] in self?.follow(caret: $0) },
        shapes: { [weak self] shape in
          self?.pane?.input.shaped(shape, at: .seconds(CACurrentMediaTime()))
          self?.marks.look(shape)
        },
        share: { [weak self] items in
          if let self {
            ShareFiles.present(items, over: self) { [weak self] up in
              self?.pane?.sharing(up)
            }
          }
        }
      )
      follow(pane?.input)
    }

    isolated deinit {
      coaster.stop()
      glider.stop()
      zoomFrames.stop()
      followTicks.stop()
      flight.ends()
      hintTimer?.cancel()
      mapTimer?.cancel()
      pane?.input.unfollow(for: self)
      // Gone, it holds no keys, whatever it last said.
      pane?.input.keyChanged(nil, for: self)
    }

    /// Reads the pane again: a new scale or shape lays the stage out afresh, and VoiceOver reads the visit as it
    /// stands. Who takes the keys never changes here, inside SwiftUI's update (``askForKeys()``).
    func update() {
      guard let pane else {
        return
      }
      if shown?.shape != pane.shape {
        stopZoom()
      }
      if shown?.zoom != pane.zoom || shown?.shape != pane.shape || shown?.points != pane.points {
        noteShown()
        setNeedsLayout()
      }
      let covered = pane.covered
      let moved = pane.zoom != standingZoom || pane.standing != standing
      if covered.bottom != cover || covered.top != coverTop || moved {
        standing = pane.standing
        standingZoom = pane.zoom
        cover = covered.bottom
        coverTop = covered.top
        coverChanged = true
        setNeedsLayout()
        // A zoom to type under way lands in the room as it is now; at rest, the caret is looked at again in it.
        if zooming.isIdle {
          roomMoved = true
        } else {
          reaim()
        }
      }
      // The pad's foot moves with a keyboard or the strip though the picture lays out the same, as its top does under a
      // fold as the keys row comes or goes, and the map's buttons on the pad with it; so too as the stats come or go.
      let desk = pane.room?.halves?.desk
      let stats = pane.chrome?.padStats != nil
      if pane.lead != lead {
        lead = pane.lead
        setNeedsLayout()
      }
      if pane.room?.cover != padFoot || desk != padDesk || stats != padStats {
        padFoot = pane.room?.cover
        padDesk = desk
        padStats = stats
        refreshMap()
      }
      apply(pane.input.touchMode)
      watchFingers()
      gestures.takesSides = fills
      keepSwipeBack()
      followHinge(pane.chrome != nil)
      accessibilityLabel = pane.chrome?.screenLabel
      if let chrome = pane.chrome, zoomActions.isEmpty {
        zoomActions = zoomActions(fit: chrome.fit)
      }
      typer.accessibilityLabel = pane.chrome.map { MobileWords.typingTo($0.name) }
      placeTyper()
    }

    /// Notes what the stage lays out for now, as the pane says.
    func noteShown() {
      if let pane {
        shown = (pane.zoom, pane.shape, pane.points)
      }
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
      watchFingers()
    }

    /// A touch where the keys row, the strip of typed text or Echo's keyboard stand is theirs alone, at the room's
    /// foot or under a fold, and one on the crease is nobody's: the stage takes none there, so the row's middle scrolls
    /// under a finger in either way of pointing, and a thumb between the keys never clicks the Mac.
    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
      guard super.point(inside: point, with: event), point.y < bounds.maxY - cover else {
        return false
      }
      return pane?.room?.halves?.between.contains(point.y) != true
    }

    // The whole display flies from where it shows on the glass now to where the page has it once laid out.
    private func flies(filling fills: Bool) {
      guard let window, let shown = canvas.layer.presentation(), let glass = window.layer.presentation() else {
        return
      }
      let from = shown.convert(shown.bounds, to: glass)
      // A zoom still settling would rest in the room it was let go in.
      stopZoom()
      if fills {
        mapStays()
      }
      flight.begins(in: window, fills: fills, reduced: marks.reduceMotion, from: from) { [weak self] in
        self?.onGlass(CGRect(x: 0, y: 0, width: 1, height: 1))
      }
    }

    override func layoutSubviews() {
      super.layoutSubviews()
      guard let pane else {
        return
      }
      // While a zoom moves, what the picture's view holds is transformed where the scroll view stands for it; while it
      // settles, the settle moves the picture's view to where it comes to rest. Nothing is laid out meanwhile, so the
      // Mac is asked for nothing new until the zoom is let go, which asks for where it will rest.
      switch zooming {
      case .idle:
        break
      case .following(let follow):
        show(follow.pinch)
        return
      case .settling:
        return
      }
      scroller.frame = pictureFrame ?? bounds
      corners.frame = bounds
      // The middle kept before the picture's view changes size, which scrolls it as it goes.
      let middle = pane.middle
      let layout = StageLayout(
        room: scroller.bounds.size,
        shown: uncovered.size,
        zoom: pane.zoomed,
        display: pane.shape,
        points: pane.points,
        nativeScale: nativeScale,
        lead: pane.lead
      )
      let refolded = layout.margin.width != self.layout?.margin.width
      let moved = layout.size != self.layout?.size || scroller.bounds.size != laidRoom || reopens || refolded
      reopens = false
      self.layout = layout
      laidRoom = scroller.bounds.size
      // A zoom stopped as the fingers moved leaves its transform, which goes as the stage lays out again.
      if !CATransform3DIsIdentity(canvas.layer.sublayerTransform) {
        canvas.layer.sublayerTransform = CATransform3DIdentity
      }
      sizeCanvas(layout.size)
      // The layer follows the stage at once, without the implicit animation a sublayer's changes get.
      CALayer.atOnce {
        pane.metalLayer.contentsScale = nativeScale
      }
      placeLayer()
      marks.keepSize(under: 1)
      scroller.contentSize = layout.size
      let margin = layout.margin
      // Past Fit the Mac's bottom can be scrolled up above a keyboard, and a picture shorter than what shows stands
      // anywhere down it; at Fit the card rises clear of a keyboard instead.
      let covered = layout.fits ? .zero : cover
      scroller.contentInset = UIEdgeInsets(
        top: margin.height,
        left: margin.width,
        bottom: margin.height + covered,
        right: layout.trailing
      )
      scrollsItself()
      gestures.takesSides = fills
      // Zoomed, a new size or room shows the same middle as before, and the picture's top left with none; as the row
      // goes, the part shown comes back inside the picture rather than leaving a band past its foot.
      if !layout.fits, moved {
        scroller.contentOffset = layout.offset(opening(layout, about: middle), room: uncovered.size)
      } else if !layout.fits, coverChanged {
        scroller.contentOffset = layout.offset(scroller.contentOffset, room: uncovered.size)
      }
      coverChanged = false
      placeShown()
      mapFollows(scale: 1, offset: scroller.contentOffset)
      placeTyper()
      placePointer()
      keepPointerInSight()
      pane.resize(layout.viewport, window: window?.bounds.size ?? .zero, shown: shownPart(layout))
      if roomMoved {
        roomMoved = false
        if !layout.fits {
          pane.roomChangedAtCaret()
        }
      }
    }

    // The picture's view takes its new size at once, at its scroll view's top left, and is drawn from the size it
    // showed to the new one in the animation the stage lays out in, if any, so what it draws rides with the card
    // (``CanvasRefit``).
    private func sizeCanvas(_ size: CGSize) {
      guard canvas.bounds.size != size else {
        return
      }
      let drawn = canvas.layer.presentation() ?? canvas.layer
      let shown = drawn.bounds.size.applying(CATransform3DGetAffineTransform(drawn.transform))
      let start = CanvasRefit.start(shown: CGSize(width: abs(shown.width), height: abs(shown.height)), size: size)
      UIView.performWithoutAnimation {
        canvas.bounds = CGRect(origin: .zero, size: size)
        canvas.center = start.center
        canvas.transform = start.transform
      }
      let rest = CanvasRefit.rest(size)
      canvas.center = rest.center
      canvas.transform = rest.transform
    }

    /// Another display shows: a zoom, a follow of the caret, a coast or a glide under way stops where it is, the caret
    /// kept in sight is forgotten, and the stage lays out afresh about the middle kept for the new one.
    ///
    /// - Returns: Whether the stage lays out, as it does in a window.
    func switched() -> Bool {
      stopZoom()
      stopFollowing()
      keptCaret = nil
      coaster.stop()
      glider.stop()
      gliding = EdgeGlide()
      reopens = true
      setNeedsLayout()
      return window != nil
    }

    // The drawn pointer stands where the Mac's pointer is in the picture as laid out now.
    private func placePointer() {
      if marks.showsPointer, let input = pane?.input {
        marks.showPointer(at: input.pointerPoint(in: canvas.bounds.size))
      }
    }

    // Where a zoom opens: about the middle the pane kept, else at the picture's top left, at the top of what shows; in
    // full screen, where the picture opens past its sides unasked, else about its middle.
    private func opening(_ layout: StageLayout, about middle: CGPoint?) -> CGPoint {
      guard let middle = middle ?? (fills ? StagePane.centre : nil) else {
        return CGPoint(x: -layout.margin.width, y: .zero)
      }
      return ShownPart.offset(middle: middle, room: uncovered.size, picture: layout.size)
    }
  }
#endif
