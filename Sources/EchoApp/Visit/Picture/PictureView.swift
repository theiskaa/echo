import AppKit
import EchoFront
import EchoViewer
import EchoWire
import QuartzCore

/// The view the shared Mac's picture is drawn in: a `CAMetalLayer` over all of it, or over the part of the display the
/// pictures show while zoomed, with the stills that stand for pictures no longer drawn under it; and the place the
/// person's pointer, clicks, scrolls, pinches and keys are taken from while its window is key. While input is
/// taken, this Mac's pointer over the picture takes the shape of the other Mac's, which leaves its own out of the
/// picture for a viewer that controls; otherwise it is the arrow.
final class PictureView: NSView {
  let metalLayer = CAMetalLayer()
  /// What the view shows of the picture: the layer and the stills under it, which a zoom under way moves whole as a
  /// transform of them as laid out.
  let canvas = CALayer()
  /// Where the visit's input goes, while a visit shows.
  var input: VisitInput?
  /// Receives each key the view takes, and whether it is the ⌘V that pastes: this Mac's own repeats never come.
  var onKey: (Key, _ isPaste: Bool) -> Void = { _, _ in }
  /// Receives the code of each key up the view drops as its down never went, as the control shortcut's.
  var onLift: (UInt16) -> Void = { _ in }
  /// Told on ⌃⌘K while input is taken, which opens the command palette rather than going to the other Mac.
  var onPalette: () -> Void = {}
  /// Receives where the person pressed the primary button on the picture, as shares of the display, once the press
  /// went to the other Mac.
  var onClick: (CGPoint) -> Void = { _ in }
  /// Told as the person moves what shows themselves, as the picture glides with the pointer at its edge.
  var onHandMove: () -> Void = {}
  /// Told as the picture starts gliding with the pointer at its edge, with true, and as it stops, with false.
  var onGlide: (Bool) -> Void = { _ in }
  /// Told as the person's wheel or trackpad moves to scroll the other Mac, while input goes there.
  var onScrollThere: () -> Void = {}
  /// Receives each step of a pinch on the trackpad over the picture, which zooms it here and never goes to the other
  /// Mac.
  var onPinch: (NSEvent) -> Void = { _ in }
  /// Receives each step of a scroll that zooms the picture here, as one with ⌘ begun while watching does, from its
  /// start to its end and the coast after it, whatever control does meanwhile.
  var onScrollZoom: (NSEvent) -> Void = { _ in }
  /// The generation of the picture placed last: the part of the display its pictures show, nil for all of it, and
  /// their pixels; nil before one is placed. The layer stands over that part, on whole pixels, its drawables at those
  /// pixels whatever the view's size, so each of the generation's pictures goes through a gate that checks the size
  /// it was drawn at, and the layer scales it as the view grows or shrinks under a zoom.
  var placed: (region: Region?, pixels: CGSize)? {
    didSet {
      needsLayout = true
    }
  }
  /// Whether control is chosen, so ⌘+ and ⌘- reach no menu while input waits, as under the sidebar: they are the other
  /// Mac's keys then.
  var controlChosen = false
  /// Whether input is taken: only while controlling with the window key.
  var isTakingInput = false {
    didSet {
      if !isTakingInput {
        glide.stop()
        drag.interrupt()
      }
      if isTakingInput != oldValue {
        showPointer()
      }
    }
  }
  /// The other Mac's pointer's shape, as it last said: the arrow until it says, and as a visit begins and ends.
  var pointerShape = PointerShape.arrow {
    didSet {
      if pointerShape != oldValue {
        showPointer()
      }
    }
  }
  /// The shape this Mac's pointer has over the picture: the other Mac's while input is taken, else the arrow.
  var shownPointer: PointerShape {
    isTakingInput ? pointerShape : .arrow
  }
  /// Whether the picture is at 100%, larger than its scroll view: near an edge while controlling, it moves.
  var isScrolling = false {
    didSet {
      guard isScrolling != oldValue else {
        return
      }
      if !isScrolling {
        glide.stop()
      }
      needsLayout = true
    }
  }
  /// How a zoom under way shows what the view holds, from where it is laid out and scrolled: the identity while none
  /// moves it. Input maps through it, so a click lands where the picture shows; the picture doesn't glide meanwhile.
  var shown = CGAffineTransform.identity {
    didSet {
      guard shown != oldValue else {
        return
      }
      if !shown.isIdentity {
        glide.stop()
      }
      CATransaction.begin()
      CATransaction.setDisableActions(true)
      canvas.setAffineTransform(shown)
      CATransaction.commit()
      // At rest, the part the pictures show stands on whole pixels again.
      if shown.isIdentity {
        placeLayer()
      }
    }
  }
  /// The other display's shape, which input maps to; at Fit the view is given that shape, so no bars are drawn.
  var shape = CGSize.zero
  /// Whether the control shortcut's key is down, from its press here to its key up.
  var holdsShortcut: Bool {
    shortcutPress.isHeld
  }

  private let events: PaneEvents
  private let shortcut: () -> ControlShortcut
  private let hostWindow: () -> NSWindow?

  // Where the picture is drawn, as the renderer letterboxes it.
  private var area: CGRect {
    InputMapping.picture(of: shape, in: bounds)
  }

  // What of the picture can be seen, in the view as laid out: through a zoom under way, all that shows in the room the
  // view is scrolled in, past the view's own edge too.
  private var seen: CGRect {
    let room = clip.map { convert($0.bounds, from: $0) } ?? visibleRect
    return area.intersection(room.applying(shown.inverted()))
  }

  // The view the picture is scrolled in, whose bounds are what shows.
  private var clip: NSClipView? {
    enclosingScrollView?.contentView
  }

  // At 100% while controlling, the picture glides with the pointer near the visible part's edge, and the pointer's
  // place on the picture follows the glide.
  private lazy var glide = PictureGlide(view: self) { [weak self] in
    guard let self else { return false }
    return isScrolling && isTakingInput && shown.isIdentity
  } moved: { [weak self] in
    self?.onHandMove()
    self?.sendPointer(at: $0)
  } gliding: { [weak self] in
    self?.onGlide($0)
  }
  // The control shortcut's key, from its press to its key up, which never goes to the other Mac.
  private var shortcutPress = ShortcutPress()
  // Whether the scroll under way zooms the picture, as it began.
  private var scrollZooms = false
  // Whether the scroll under way goes to the other Mac, as it began over the picture as it shows.
  private var scrollGoes = true
  // A press carried out of the picture, and the drag here that may take over from it.
  private lazy var drag = PictureDrag { [weak self] in
    self?.input?.input($0)
  } onPicture: { [weak self] in
    self?.place(onScreen: $0)
  }

  /// Creates the view, taking no input yet.
  ///
  /// - Parameters:
  ///   - events: What the person does on the picture while only watching, the control shortcut, and files dragged
  ///     and dropped on it.
  ///   - shortcut: The shortcut that takes control and gives it back, as the person has it now, which stays this
  ///     Mac's.
  ///   - window: The window the view is in, where a drag out of the picture maps the screen: AppKit's own reference
  ///     is unsafe to read.
  init(events: PaneEvents, shortcut: @escaping () -> ControlShortcut, window: @escaping () -> NSWindow?) {
    self.events = events
    self.shortcut = shortcut
    hostWindow = window
    super.init(frame: .zero)
    PictureLayer.setUp(metalLayer)
    // While the view changes size, as the window is resized, the last picture keeps its own shape until the next is
    // drawn, rather than stretching.
    metalLayer.contentsGravity = .resizeAspect
    wantsLayer = true
    // Laid out from the view's own origin, so a transform of it is one of the view's points.
    canvas.anchorPoint = .zero
    canvas.addSublayer(metalLayer)
    layer?.addSublayer(canvas)
    let promised = NSFilePromiseReceiver.readableDraggedTypes.map { NSPasteboard.PasteboardType($0) }
    registerForDraggedTypes([.fileURL] + promised)
  }

  /// The shared Mac offered what its drag carries, as the press left the picture: a drag of it begins here, if the
  /// press is still held and out of the picture.
  ///
  /// - Parameters:
  ///   - offered: The drag offered.
  ///   - start: Starts the fetch once a place on this Mac takes the drop.
  func drag(_ offered: DragOffered, start: @escaping @Sendable (DragDelivery) -> Void) {
    drag.offered(offered, from: self, start: start)
  }

  /// The visit is being left: a drag out of the picture ends there now, before everything is let go.
  func endDrag() {
    drag.interrupt()
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    nil
  }

  /// Where this Mac's pointer is over the part of the picture that can be seen, as shares of the display; nil where it
  /// is elsewhere.
  var pointerPlace: CGPoint? {
    guard let window = hostWindow() else {
      return nil
    }
    let point = onPicture(window.mouseLocationOutsideOfEventStream)
    guard seen.contains(point) else {
      return nil
    }
    let (x, y) = InputMapping.position(point, in: area)
    return CGPoint(x: Pointer.share(x), y: Pointer.share(y))
  }

  /// The view's size in pixels.
  var pixels: CGSize {
    scale.pixels(bounds.size)
  }

  /// This Mac's pixels for each of its points here: its window's screen's, or the one set in its place.
  var scale: PixelScale {
    PixelScale(setScale ?? convertToBacking(NSSize(width: 1, height: 1)).width)
  }

  /// The pixels for each point the view takes in place of its screen's, as a test sets them so nothing it lays out
  /// depends on which screen is main; nil for its screen's.
  var setScale: CGFloat? {
    didSet {
      metalLayer.contentsScale = scale.factor
      needsLayout = true
    }
  }

  override var acceptsFirstResponder: Bool {
    true
  }

  override func layout() {
    super.layout()
    standCanvas()
  }

  // Sized again as a zoom lays the view out where it rests, what it holds stands at once in the same transaction as
  // the transform that showed it goes, so no refresh shows the one without the other.
  override func setFrameSize(_ newSize: NSSize) {
    super.setFrameSize(newSize)
    standCanvas()
  }

  /// Rounds the picture's corners by `radius`, clipping it there, or neither for none: the view's own while the
  /// picture shows as laid out; while a zoom shows it at another size, what the view holds, by `radius` at the size it
  /// shows, as it may show past the view's own edge.
  ///
  /// - Parameters:
  ///   - radius: The radius, in points as it shows; nil for no corners and no clipping.
  ///   - scale: How much larger than laid out the picture shows.
  func roundCorners(_ radius: CGFloat?, scale: CGFloat) {
    let moving = !shown.isIdentity
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    layer?.cornerRadius = moving ? .zero : radius ?? .zero
    layer?.masksToBounds = !moving && radius != nil
    canvas.cornerRadius = moving && scale > 0 ? (radius ?? .zero) / scale : .zero
    canvas.masksToBounds = moving && radius != nil
    CATransaction.commit()
  }

  override func viewDidChangeBackingProperties() {
    super.viewDidChangeBackingProperties()
    metalLayer.contentsScale = scale.factor
    placeLayer()
  }

  /// Where a part of the display stands in the view, on whole pixels at rest; all of the view for all of it. While a
  /// zoom shows the view at another size, the part stands exactly where it is, as whole pixels of the view as laid out
  /// would be parts of one as it shows, and input maps to the display exactly.
  ///
  /// - Parameter region: The part; nil for all of the display.
  /// - Returns: Its frame, in the view's points from its foot.
  func frame(of region: Region?) -> CGRect {
    guard let region else {
      return bounds
    }
    let whole = scale.pixels(bounds.size)
    let snap: (CGFloat) -> CGFloat = shown.isIdentity ? { $0.rounded() } : { $0 }
    let left = snap(CGFloat(Pointer.share(region.x)) * whole.width)
    let right = snap(CGFloat(Pointer.share(region.x + region.width)) * whole.width)
    let top = snap(CGFloat(Pointer.share(region.y)) * whole.height)
    let foot = snap(CGFloat(Pointer.share(region.y + region.height)) * whole.height)
    let pixels = NSRect(x: left, y: whole.height - foot, width: right - left, height: foot - top)
    return scale.points(pixels)
  }

  // What the view holds stands over all of it, and the layer in it over the part the pictures show.
  private func standCanvas() {
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    canvas.bounds = bounds
    CATransaction.commit()
    placeLayer()
  }

  // The layer stands over the part the pictures show, its drawable at their pixels; before any generation is placed,
  // over all of the view at its pixels.
  private func placeLayer() {
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    metalLayer.frame = frame(of: placed?.region)
    metalLayer.drawableSize = placed?.pixels ?? pixels
    CATransaction.commit()
  }

  // While a zoom shows the picture larger than the view as laid out, the picture where it shows past the view's own
  // edge is the view's too, so a press there lands on it.
  override func hitTest(_ point: NSPoint) -> NSView? {
    guard !shown.isIdentity, let clip else {
      return super.hitTest(point)
    }
    let onPicture = convert(point, from: clip)
      .applying(shown.inverted())
    guard area.contains(onPicture) else {
      return super.hitTest(point)
    }
    return self
  }

  override func updateTrackingAreas() {
    super.updateTrackingAreas()
    for area in trackingAreas {
      removeTrackingArea(area)
    }
    let options: NSTrackingArea.Options = [
      .mouseMoved, .mouseEnteredAndExited, .cursorUpdate, .activeInKeyWindow, .inVisibleRect,
    ]
    addTrackingArea(NSTrackingArea(rect: .zero, options: options, owner: self))
  }

  override func cursorUpdate(with event: NSEvent) {
    shownPointer.cursor.set()
  }

  override func mouseMoved(with event: NSEvent) {
    move(event)
    showPointer()
  }

  override func draggingEntered(_ sender: any NSDraggingInfo) -> NSDragOperation {
    dragged(sender)
  }

  override func draggingUpdated(_ sender: any NSDraggingInfo) -> NSDragOperation {
    dragged(sender)
  }

  override func draggingExited(_ sender: (any NSDraggingInfo)?) {
    events.dragEnded()
  }

  override func draggingEnded(_ sender: any NSDraggingInfo) {
    events.dragEnded()
  }

  override func performDragOperation(_ sender: any NSDraggingInfo) -> Bool {
    let point = onPicture(sender.draggingLocation)
    guard sender.draggingSource == nil, area.contains(point), events.dragging(true) else {
      return false
    }
    let (x, y) = InputMapping.position(point, in: area)
    events.dropped(sender.draggingPasteboard, x, y)
    return true
  }

  // A drag Echo itself began, as the drop it posts for a Mac viewing this one, never goes on to a third Mac.
  private func dragged(_ sender: any NSDraggingInfo) -> NSDragOperation {
    guard sender.draggingSource == nil else {
      return []
    }
    return events.dragging(area.contains(onPicture(sender.draggingLocation))) ? .copy : []
  }

  override func mouseExited(with event: NSEvent) {
    glide.stop()
    // The other Mac's shape stays over its picture alone.
    if shownPointer != .arrow {
      NSCursor.arrow.set()
    }
  }

  override func viewWillMove(toWindow newWindow: NSWindow?) {
    super.viewWillMove(toWindow: newWindow)
    if newWindow == nil {
      glide.stop()
    }
  }

  override func mouseDragged(with event: NSEvent) {
    move(event)
    // How far the press is out of the picture is measured as it shows, whatever the zoom.
    if isTakingInput {
      drag.moved(event, at: convert(event.locationInWindow, from: nil), picture: seen.applying(shown), in: self)
    }
  }

  override func rightMouseDragged(with event: NSEvent) {
    move(event)
  }

  override func otherMouseDragged(with event: NSEvent) {
    move(event)
  }

  override func mouseDown(with event: NSEvent) {
    guard isTakingInput else {
      events.watchingInput()
      return
    }
    drag.pressed(onPicture: area.contains(onPicture(event.locationInWindow)))
    click(event, down: true)
  }

  override func mouseUp(with event: NSEvent) {
    // A drag here that carries the press lets the button go there itself, as it ends.
    guard !drag.released() else {
      return
    }
    click(event, down: false)
  }

  override func rightMouseDown(with event: NSEvent) {
    click(event, down: true)
  }

  override func rightMouseUp(with event: NSEvent) {
    click(event, down: false)
  }

  override func otherMouseDown(with event: NSEvent) {
    click(event, down: true)
  }

  override func otherMouseUp(with event: NSEvent) {
    click(event, down: false)
  }

  override func scrollWheel(with event: NSEvent) {
    switch route(event) {
    case .zoom:
      onScrollZoom(event)
    case .view:
      // Watching past Fit, the wheel moves the picture here.
      super.scrollWheel(with: event)
    case .mac:
      scrollThere(event)
    }
  }

  // Where a scroll goes, decided as a trackpad's gesture or a wheel's step begins; one that began zooming zooms to its
  // end and through its coast, so the zoom always gets its end.
  private func route(_ event: NSEvent) -> ScrollRoute {
    let begins = event.phase == .began || event.phase == .mayBegin
    if begins || (event.phase.isEmpty && event.momentumPhase.isEmpty) {
      let held = Modifiers(event.modifierFlags)
      scrollZooms = ScrollRoute(controlling: isTakingInput, held: held) == .zoom
    }
    if scrollZooms {
      return .zoom
    }
    return ScrollRoute(controlling: isTakingInput, held: [])
  }

  private func scrollThere(_ event: NSEvent) {
    // A gesture beginning, or a step of a mouse's wheel, off the picture as it shows, as a zoom under way leaves room
    // in the view, scrolls nothing there; one that began on it goes on to its end, wherever the pointer goes.
    let steps = event.phase.isEmpty && event.momentumPhase.isEmpty
    if steps || event.phase == .mayBegin || event.phase == .began {
      scrollGoes = shown.isIdentity || seen.contains(onPicture(event.locationInWindow))
    }
    guard scrollGoes else {
      return
    }
    // Where the wheel is goes first, as a gesture begins and with each step of a mouse's wheel: the other Mac scrolls
    // what is under its pointer, which control taken by the keyboard or a new display left elsewhere.
    if event.phase == .began || steps {
      sendPointer(at: onPicture(event.locationInWindow))
    }
    if event.scrollingDeltaX != 0 || event.scrollingDeltaY != 0 {
      onScrollThere()
    }
    send(
      .scroll(
        InputMapping.scroll(
          dx: event.scrollingDeltaX,
          dy: event.scrollingDeltaY,
          precise: event.hasPreciseScrollingDeltas,
          phase: event.phase,
          momentum: event.momentumPhase
        )
      )
    )
  }

  // A pinch zooms the picture here, watching or controlling: the other Mac never gets one.
  override func magnify(with event: NSEvent) {
    onPinch(event)
  }

  override func keyDown(with event: NSEvent) {
    if takesShortcut(event) {
      return
    }
    guard isTakingInput else {
      events.watchingInput()
      return
    }
    key(event, down: true)
  }

  override func keyUp(with event: NSEvent) {
    key(event, down: false)
  }

  override func flagsChanged(with event: NSEvent) {
    if isTakingInput, let key = InputMapping.modifierKey(code: event.keyCode, flags: event.modifierFlags) {
      onKey(key, false)
    }
  }

  // Shortcuts reach the key window's views before the menu; while controlling they go to the shared Mac, all but the
  // control shortcut, which takes control or gives it back here, by its key's place, so the menu only shows it, and
  // ⌃⌘K, which opens the palette here as ⌘K goes there.
  override func performKeyEquivalent(with event: NSEvent) -> Bool {
    guard event.type == .keyDown else {
      return false
    }
    if takesShortcut(event) {
      return true
    }
    guard isTakingInput else {
      return controlChosen && MenuKeys.zooms(event.charactersIgnoringModifiers, Modifiers(event.modifierFlags))
    }
    if takesPalette(event) {
      return true
    }
    // This Mac's own repeats: the other Mac's pace makes them there.
    guard !event.isARepeat else {
      return true
    }
    if InputMapping.isPaste(event.characters(byApplyingModifiers: .command), event.modifierFlags),
      let key = InputMapping.key(code: event.keyCode, down: true, flags: event.modifierFlags)
    {
      shortcutPress.fresh(event.keyCode)
      onKey(key, true)
    } else {
      key(event, down: true)
    }
    return true
  }

  /// Sends a key going up that AppKit holds back from the view while ⌘ is down.
  ///
  /// - Parameter event: A key up event.
  func keyUpWithCommand(_ event: NSEvent) {
    key(event, down: false)
  }

  private func move(_ event: NSEvent) {
    if isScrolling, isTakingInput, shown.isIdentity {
      glide.follow(convert(event.locationInWindow, from: nil), inWindow: event.locationInWindow)
    }
    sendPointer(at: onPicture(event.locationInWindow))
  }

  // Where a point in the window is on the picture as laid out, through the transform a zoom under way shows it by.
  private func onPicture(_ point: NSPoint) -> CGPoint {
    convert(point, from: nil)
      .applying(shown.inverted())
  }

  // This Mac's pointer takes the shape shown, while it is over the part of the picture that can be seen, in the key
  // window: a shape that changes as the pointer rests, or control starting or stopping, shows without a move.
  private func showPointer() {
    guard let window = hostWindow(), window.isKeyWindow else {
      return
    }
    if seen.contains(onPicture(window.mouseLocationOutsideOfEventStream)) {
      shownPointer.cursor.set()
    }
  }

  private func sendPointer(at point: CGPoint) {
    if let pointer = InputMapping.move(to: point, in: area, pressed: NSEvent.pressedMouseButtons) {
      send(.pointer(pointer))
    }
  }

  private func click(_ event: NSEvent, down: Bool) {
    let point = onPicture(event.locationInWindow)
    // A press on the bars around a letterboxed picture isn't the other Mac's; its release always goes, in case.
    guard !down || area.contains(point) else {
      return
    }
    let (x, y) = InputMapping.position(point, in: area)
    let count = UInt8(clamping: max(1, event.clickCount))
    if let click = Click(button: InputMapping.button(event.buttonNumber), down: down, count: count, x: x, y: y) {
      send(.click(click))
      if down, event.buttonNumber == 0, isTakingInput {
        onClick(CGPoint(x: Pointer.share(x), y: Pointer.share(y)))
      }
    }
  }

  // A key goes, but for the control shortcut's and for this Mac's own repeats: the other Mac's pace makes them there.
  private func key(_ event: NSEvent, down: Bool) {
    let isRepeat = down && event.isARepeat
    guard shortcutPress.sends(event.keyCode, down: down, isRepeat: isRepeat) else {
      if !down {
        onLift(event.keyCode)
      }
      return
    }
    guard !isRepeat, isTakingInput else {
      return
    }
    if let key = InputMapping.key(code: event.keyCode, down: down, flags: event.modifierFlags) {
      onKey(key, false)
    }
  }

  // Whether `event` is the control shortcut going down: it switches control once, however long it is held, and its
  // key is noted so its key up never goes to the other Mac.
  private func takesShortcut(_ event: NSEvent) -> Bool {
    let shortcut = shortcut()
    guard shortcut.matches(event.keyCode, InputMapping.modifiers(event.modifierFlags)) else {
      return false
    }
    if shortcutPress.pressed(event.keyCode, isRepeat: event.isARepeat) {
      events.event(.toggleControl)
    }
    return true
  }

  // Whether `event` is ⌃⌘K, by its key's place: its first press opens the palette, and none of it goes to the other
  // Mac. Its key up goes to the palette, or, held past it, is dropped there as its down never went.
  private func takesPalette(_ event: NSEvent) -> Bool {
    guard PaletteShortcut.controlling.matches(event.keyCode, InputMapping.modifiers(event.modifierFlags)) else {
      return false
    }
    if !event.isARepeat {
      onPalette()
    }
    return true
  }

  // Where a point on the screen is on the other Mac's display, when it is over the part of the picture that can be
  // seen, in this window and with no other window over it there.
  private func place(onScreen point: NSPoint) -> (x: UInt16, y: UInt16)? {
    guard let hostWindow = hostWindow(),
      NSWindow.windowNumber(at: point, belowWindowWithWindowNumber: 0) == hostWindow.windowNumber
    else {
      return nil
    }
    let inView = onPicture(hostWindow.convertPoint(fromScreen: point))
    return seen.contains(inView) ? InputMapping.position(inView, in: area) : nil
  }

  private func send(_ message: InputMessage) {
    if isTakingInput {
      input?.input(message)
    }
  }
}
