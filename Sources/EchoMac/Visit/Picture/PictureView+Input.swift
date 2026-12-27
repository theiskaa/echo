import AppKit
import EchoFront
import EchoViewer
import EchoWire

extension PictureView {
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

  /// This Mac's pointer moved over the picture: it goes to the other Mac, and at 100% while controlling the picture
  /// glides with it near the edge of what shows.
  func move(_ event: NSEvent) {
    if isScrolling, isTakingInput, shown.isIdentity {
      glide.follow(convert(event.locationInWindow, from: nil), inWindow: event.locationInWindow)
    }
    sendPointer(at: onPicture(event.locationInWindow))
  }

  /// Where a point in the window is on the picture as laid out, through the transform a zoom under way shows it by.
  func onPicture(_ point: NSPoint) -> CGPoint {
    convert(point, from: nil)
      .applying(shown.inverted())
  }

  /// The shape this Mac's pointer has at a point in the window: the arrow over what stands over the picture.
  func pointer(at point: NSPoint) -> PointerShape {
    isBeneathOthers(point) ? .arrow : shownPointer
  }

  /// This Mac's pointer takes the shape shown, while it is over the part of the picture that can be seen, in the key
  /// window: a shape that changes as the pointer rests, or control starting or stopping, shows without a move.
  func showPointer() {
    guard let window = hostWindow(), window.isKeyWindow else {
      return
    }
    let point = window.mouseLocationOutsideOfEventStream
    if seen.contains(onPicture(point)) {
      let shape = pointer(at: point)
      shape.cursor.set()
    }
  }

  /// Sends the other Mac's pointer to `point` on the picture as laid out, with the buttons held here.
  func sendPointer(at point: CGPoint) {
    if let pointer = InputMapping.move(to: point, in: area, pressed: NSEvent.pressedMouseButtons) {
      send(.pointer(pointer))
    }
  }

  /// Sends a press or a release of a button where it is on the picture: a press off the picture, on the bars round a
  /// letterboxed one, never goes.
  func click(_ event: NSEvent, down: Bool) {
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

  /// A key goes, but for the control shortcut's and for this Mac's own repeats: the other Mac's pace makes them there.
  func key(_ event: NSEvent, down: Bool) {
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

  /// Whether `event` is the control shortcut going down: it switches control once, however long it is held, and its
  /// key is noted so its key up never goes to the other Mac.
  func takesShortcut(_ event: NSEvent) -> Bool {
    let shortcut = shortcut()
    guard shortcut.matches(event.keyCode, InputMapping.modifiers(event.modifierFlags)) else {
      return false
    }
    if shortcutPress.pressed(event.keyCode, isRepeat: event.isARepeat) {
      events.event(.toggleControl)
    }
    return true
  }

  /// Whether `event` is ⌃⌘K, by its key's place: its first press opens the palette, and none of it goes to the other
  /// Mac. Its key up goes to the palette, or, held past it, is dropped there as its down never went.
  func takesPalette(_ event: NSEvent) -> Bool {
    guard PaletteShortcut.controlling.matches(event.keyCode, InputMapping.modifiers(event.modifierFlags)) else {
      return false
    }
    if !event.isARepeat {
      onPalette()
    }
    return true
  }

  /// Bounces Control for something typed or clicked that goes nowhere, as the person only watches; not once they chose
  /// Control, which is waiting to go on.
  func bounceControl() {
    if !controlChosen {
      events.watchingInput()
    }
  }

  /// Whether `event` is ⌘Z, ⇧⌘Z or ⌘X typed at a picture that is only watched, which asks Control to bounce as any key
  /// typed at it does: the Edit menu, asked next, would take it and do nothing.
  func editsWatched(_ event: NSEvent) -> Bool {
    guard hostWindow()?.firstResponder === self, let key = event.characters(byApplyingModifiers: .command)?.first,
      [MenuKeys.undo, MenuKeys.redo, MenuKeys.cut].contains(MenuChord(key, Modifiers(event.modifierFlags)))
    else {
      return false
    }
    bounceControl()
    return true
  }

  /// Where a point on the screen is on the other Mac's display, when it is over the part of the picture that can be
  /// seen, in this window and with no other window over it there.
  func place(onScreen point: NSPoint) -> (x: UInt16, y: UInt16)? {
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
