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
    var zooming = ZoomPhase.idle
    /// What the zoom settling waits for while the room Echo's keyboard takes is still to come.
    var waits = ZoomWaits.none
    /// Where the zoom settling cuts the picture, while the room it comes to rest in changed under it.
    var cutting: ZoomCut?
    /// Whether the room the picture shows in changed with no zoom under way, so the caret followed is looked at again
    /// once the stage has laid out in it.
    var roomMoved = false
    /// Where a double tap's second touch landed, and whether it has moved past the tap's slack, while it is down.
    var secondTouch: (at: CGPoint, moved: Bool)?
    /// How far a scroll with ⌘ has zoomed since it began, as a pinch's spread.
    var scrollSpread: CGFloat = 1
    /// The pinch the fingers or a trackpad move, while they do: where the fingers landed on the stage, which a pinch
    /// given back goes back about; the spread, the point and the speed they last asked for; and what it has still to
    /// catch up of what they did before it was let through, which each refresh shows more of until it has.
    var asked: (landed: CGPoint, spread: CGFloat, at: CGPoint, speed: CGFloat, left: PinchCatchUp?)?
    /// Whether the settle under way gives back a pinch that was no pinch, which a finger landing finishes rather than
    /// keeps halfway.
    var givingBack = false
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
    // Keeps iOS's swipe back while the page's bar is hidden.
    private let swipeBackKeeper = SwipeBackKeeper()
    // Holds off iPadOS's swipe that brings the list of Macs in, in full screen.
    private let sidebarSwipeHold = SidebarSwipeHold()
    /// Leaves iOS's swipe back to the window's edge while a finger on the page is the Mac's or the picture's.
    private(set) weak var swipeBackGuard: SwipeBackGuard?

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

    /// Whether a point of the stage is on the picture, rather than in the room around it: on what shows of it, where
    /// its card stands, as a picture shorter than what shows may stand anywhere down it.
    ///
    /// - Parameter point: The point, on the stage.
    /// - Returns: Whether it is.
    func onPicture(_ point: CGPoint) -> Bool {
      let shows = card.frame.isEmpty ? scroller.frame : card.frame
      return shows.contains(point)
    }

    // The whole display flies from where it shows on the glass now to where the page has it once laid out.
    private func flies(filling fills: Bool) {
      guard let window, let shown = canvas.layer.presentation(), let glass = window.layer.presentation() else {
        return
      }
      let from = shown.convert(shown.bounds, to: glass)
      flight.begins(in: window, fills: fills, reduced: marks.reduceMotion, from: from) { [weak self] in
        self?.onGlass(CGRect(x: 0, y: 0, width: 1, height: 1))
      }
    }

    // Where a part of the display is, in the app window's points.
    private func onGlass(_ share: CGRect) -> CGRect? {
      let size = canvas.bounds.size
      let part = CGRect(
        x: share.minX * size.width,
        y: share.minY * size.height,
        width: share.width * size.width,
        height: share.height * size.height
      )
      return window == nil ? nil : canvas.convert(part, to: nil)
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
      // Any window's key changing, and any scene's coming to the front or leaving it, may move the keys to or from
      // the stage (``StageFocus``): each is read again.
      let changes = [
        UIWindow.didBecomeKeyNotification, UIWindow.didResignKeyNotification, UIScene.didActivateNotification,
        UIScene.willDeactivateNotification,
      ]
      for name in changes {
        center.removeObserver(self, name: name, object: nil)
        if window != nil {
          center.addObserver(self, selector: #selector(keyChanged), name: name, object: nil)
        }
      }
      // This app's keyboard going and the scene going each let everything held come up on the Mac; the stage's own
      // window losing the key does as the stage is no longer in front (``StageInput/keyChanged(_:inFront:in:for:)``).
      for name in [UIResponder.keyboardWillHideNotification, UIScene.didDisconnectNotification] {
        center.removeObserver(self, name: name, object: nil)
      }
      if let window {
        center.addObserver(
          self,
          selector: #selector(keyboardWillHide),
          name: UIResponder.keyboardWillHideNotification,
          object: nil
        )
        center.addObserver(
          self,
          selector: #selector(sceneDisconnected),
          name: UIScene.didDisconnectNotification,
          object: window.windowScene
        )
      }
      keyChanged()
      guardSwipeBack()
      keepSwipeBack()
      // A zoom under way stops as the stage leaves its window, so its refreshes never run on without it.
      if window == nil {
        stopZoom()
      }
      setNeedsLayout()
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
      case .following(let pinch):
        show(pinch)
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

    /// Stands the ring and the card round what shows of the picture as it rests or scrolls.
    func placeShown() {
      standShown(shownFrame(scale: 1, offset: scroller.contentOffset, in: scroller.frame))
    }

    /// Stands what the stage draws round what shows of the picture there: the control ring and the card, which casts
    /// no shadow on a trackpad standing under it.
    ///
    /// - Parameter frame: What shows of the picture, on the stage.
    func standShown(_ frame: CGRect) {
      ring.place(frame)
      card.isBare = fills
      ring.isHidden = fills
      card.place(frame, clipped: convert(frame, to: scroller), shadowed: !padStands(under: frame))
    }

    // Whether the trackpad stands in the room under the picture, rather than being the picture: as it begins below the
    // top of what shows of the picture, also while its place is told after the picture grew over the one it had. A
    // picture that is the pad may rise past the stage's top for Echo's keyboard, and its pad then begins at that top.
    private func padStands(under picture: CGRect) -> Bool {
      guard pane?.input.roomIsTrackpad == true, let pad else {
        return false
      }
      return pad.minY > max(picture.minY, .zero)
    }

    /// The screen's pixels per point as the panel draws them.
    var nativeScale: CGFloat {
      window?.windowScene?.screen.nativeScale ?? traitCollection.displayScale
    }

    /// Stands the layer over the part of the display the pictures drawn now show, at once, drawing them at their own
    /// pixels, and the stills where theirs show: on whole pixels at rest, and as they are while a zoom moves, so the
    /// zoom's transform scales them with the picture and they come to whole pixels once, as it rests.
    func placeLayer() {
      guard let pane, let layout else {
        return
      }
      let snapped = zooming.isIdle
      let layer = layout.layer(for: pane.region, snapped: snapped)
      CALayer.atOnce {
        pane.metalLayer.frame = layer.frame
        pane.metalLayer.drawableSize = pane.pictures ?? layer.pixels
      }
      pane.stills.place({ layout.layer(for: $0, snapped: snapped).frame }, region: pane.region)
      cornerMoved()
    }

    /// How many of the screen's pixels across a part of the display spans at the zoom shown, or the one a zoom under
    /// way comes to rest at.
    ///
    /// - Parameter region: The part; nil for all of the display.
    /// - Returns: The pixels.
    func spans(_ region: Region?) -> CGFloat {
      guard let pane, let points = pane.points, let zoom = pane.zoomed ?? pane.fit else {
        return .zero
      }
      let share = region.map { CGFloat(Pointer.share($0.width)) } ?? 1
      return share * points.width * zoom * nativeScale
    }

    /// What of the display shows with the picture scrolled to `offset`, as shares of it; nil at Fit.
    ///
    /// - Parameters:
    ///   - layout: The picture as laid out.
    ///   - offset: Where it scrolled to; where it is unless said.
    /// - Returns: The part.
    func shownPart(_ layout: StageLayout, at offset: CGPoint? = nil) -> CGRect? {
      guard !layout.fits else {
        return nil
      }
      let from = offset ?? scroller.contentOffset
      return ShownPart(offset: CGPoint(x: from.x, y: from.y + coverTop), room: uncovered.size, picture: layout.size)
        .rect
    }

    // The drawn pointer stands where the Mac's pointer is in the picture as laid out now.
    private func placePointer() {
      if marks.showsPointer, let input = pane?.input {
        marks.showPointer(at: input.pointerPoint(in: canvas.bounds.size))
      }
    }

    /// Whether the scroll view scrolls by itself: at 100%, but while the person controls the Mac, whose own scrolls
    /// the pointer's and fingers' are then, only to two fingers in Touch mode, and not while the Pencil is down.
    /// While controlling it takes fingers alone, so a trackpad's or wheel's scroll goes to the Mac.
    func scrollsItself() {
      let zoomed = pane.map { StageRules.zoomed($0.zoom, shape: $0.shape) } ?? false
      let controlling = pane?.input.controlling == true
      let mode = pane?.input.touchMode ?? .touch
      scroller.isScrollEnabled = StageRules.scrollsItself(
        zoomed: zoomed,
        controlling: controlling,
        mode: mode,
        pencilDown: gestures.pencilDown
      )
      scroller.bounces = !fills
      let pan = scroller.panGestureRecognizer
      pan.allowedScrollTypesMask = controlling ? [] : .all
      pan.allowedTouchTypes = controlling ? StageGestures.fingerTouches : Self.anyTouch
      let fingers = StageRules.panFingers(controlling: controlling)
      pan.minimumNumberOfTouches = fingers.lowerBound
      pan.maximumNumberOfTouches = fingers.upperBound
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

    /// Where the picture's view stands on the stage, less what a keyboard covers at its foot and the bar at its top.
    var uncovered: CGRect {
      let picture = scroller.frame
      let height = max(.zero, picture.height - cover - coverTop)
      return CGRect(x: picture.minX, y: picture.minY + coverTop, width: picture.width, height: height)
    }

    // Where a zoom opens: about the middle the pane kept, else at the picture's top left, at the top of what shows; in
    // full screen, where the picture opens past its sides unasked, else about its middle.
    private func opening(_ layout: StageLayout, about middle: CGPoint?) -> CGPoint {
      guard let middle = middle ?? (fills ? StagePane.centre : nil) else {
        return CGPoint(x: -layout.margin.width, y: .zero)
      }
      return ShownPart.offset(middle: middle, room: uncovered.size, picture: layout.size)
    }

    // The input's changes the stage follows: control starting or stopping, which also stands the card again as a
    // zoomed picture keeps the trackpad under it or not, the keys taken or not, the on-screen keyboard asked for or
    // not, and a let go, which cuts short what the stage has under way.
    private func follow(_ input: StageInput?) {
      let follower = StageFollower(
        controlChanged: { [weak self] _ in
          self?.apply(self?.pane?.input.touchMode ?? .touch)
          self?.pane?.restand()
        },
        keysChanged: { [weak self] in self?.askForKeys() },
        letGo: { [weak self] in self?.stopAll() },
        cut: { [weak self] in self?.cutGestures() },
        typedChanged: { [weak self] in
          // Unstructured: the keyboard is told once the call it may be in has returned, never inside it; it reads the
          // text as it stands then.
          Task {
            self?.typer.reread()
          }
        },
        padHeld: { [weak self] in self?.showHeld() }
      )
      input?.follow(for: self, follower)
    }

    // Everything the stage has under way stops: what its gestures have under way is cut short, the drawn pointer
    // hides and no edge of the map shows a push.
    private func stopAll() {
      cutGestures()
      marks.showPointer(at: nil)
      pushed = .zero
      map.pushes(.zero)
    }

    // A press, a pinch or a finger's gesture in progress is cut short, the pad's stroke with its wake, a coast or glide
    // ends, and the loupe goes.
    private func cutGestures() {
      gestures.cutShort()
      cutPad()
      heldButton = nil
      coaster.stop()
      endGlide()
      gliding = EdgeGlide()
      marks.hideLoupe()
      holdMark.fade()
      fingers = StageFingers()
    }

    // The fingers' gestures and the scroll view as fingers point and control stands, set again only as either changes;
    // the drawn pointer goes in Touch mode and while watching. A change of how fingers point while controlling lets go
    // of a button a finger holds by the way it was pressed, before the gestures change under it.
    private func apply(_ mode: TouchMode) {
      let controlling = pane?.input.controlling == true
      if controlling, let was = gestures.mode, was != mode {
        pane?.input.letGoOfPointer(in: canvas.bounds.size)
      }
      guard gestures.apply(mode, controlling: controlling) else {
        return
      }
      if mode == .touch || !controlling {
        marks.showPointer(at: nil)
      } else if let input = pane?.input {
        // Trackpad mode's pointer shows as control begins, where the first tap will click.
        marks.showPointer(at: input.pointerPoint(in: canvas.bounds.size))
      }
      keepPointerInSight()
      watchFingers()
      scrollsItself()
    }

    /// Puts a guard of iOS's swipe back on the window the stage is in, made anew, as one iOS lost a finger of may
    /// never begin again.
    func guardSwipeBack() {
      if let last = swipeBackGuard {
        last.view?.removeGestureRecognizer(last)
      }
      guard let window else {
        return
      }
      let made = SwipeBackGuard { [weak self] in self?.holdsSwipeBack($0) ?? false }
      window.addGestureRecognizer(made)
      swipeBackGuard = made
    }

    // Whether a finger that lands on the page never swipes back, as the visit stands now.
    private func holdsSwipeBack(_ finger: UITouch) -> Bool {
      guard let pane else {
        return false
      }
      return StageRules.holdsSwipeBack(
        from: finger.location(in: nil).x,
        zoomed: pane.zoom != .fit,
        controlling: pane.input.controlling,
        covered: pane.input.covered,
        dragging: pane.input.padHolds,
        fills: fills
      )
    }

    // Beside the rail, which has Back, the page's bar is hidden, and iOS would turn its swipe back off with it. In full
    // screen it stays off, and so does the one that brings the list of Macs in: the left edge brings Echo's keys.
    private func keepSwipeBack() {
      swipeBackKeeper.keep(besideRail && !fills && window != nil ? navigation : nil)
      sidebarSwipeHold.hold(fills && window != nil ? split : nil)
    }

    // A keyboard is going: this app's own, not another app's beside it, and while this stage's window is the key one,
    // whose text input it belongs to.
    @objc private func keyboardWillHide(_ notification: Notification) {
      guard notification.userInfo?[UIResponder.keyboardIsLocalUserInfoKey] as? Bool ?? true,
        window?.isKeyWindow == true
      else {
        return
      }
      pane?.input.keyboardWillHide()
    }

    // The stage's scene disconnected.
    @objc private func sceneDisconnected() {
      pane?.input.sceneDisconnected()
    }

    @objc func keyChanged() {
      let scene = window?.windowScene
      let role = (scene?.session.role ?? .windowApplication).rawValue
      // Only the app's own scenes count: a scene of the system's in the app, as the keyboard's, has a role of its own.
      let others = UIApplication.shared.connectedScenes
        .compactMap { $0 as? UIWindowScene }
        .filter { $0 !== scene }
        .map { other -> StageFocus.Scene in
          (other.session.role.rawValue, other.activationState == .foregroundActive, other.keyWindow != nil)
        }
      let windowIsKey = window?.isKeyWindow == true
      // A stage out of its window says nothing, so one leaving never takes the keys from one that came in its place.
      let hasKeys = window.map { _ in StageFocus.has(windowIsKey: windowIsKey, role: role, others: others) }
      let frontmost = traitCollection.activeAppearance != .inactive
      let inFront = StageFocus.inFront(windowIsKey: windowIsKey, frontmost: frontmost)
      pane?.input.keyChanged(hasKeys, inFront: hasKeys.map { _ in inFront }, in: canvas.bounds.size, for: self)
      askForKeys()
    }
  }
#endif
