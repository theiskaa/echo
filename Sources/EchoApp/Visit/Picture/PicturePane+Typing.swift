import AppKit
import EchoFront
import EchoUI
import EchoWire

extension PicturePane {
  /// How the pane shows the picture now, as typing reads it at each key: whether the person's input goes to the other
  /// Mac, Fit or 100%, Zoom to Type, and the display's size.
  var typingRoom: PaneTyping.Room {
    var room = PaneTyping.Room(controlling: input.controlling, scale: scale, zoomsToType: zoomsToType)
    if let display, display.pointWidth > 0, display.pointHeight > 0 {
      room.points = CGSize(width: Int(display.pointWidth), height: Int(display.pointHeight))
    }
    return room
  }

  /// The sizes of Fit and 100% in this Mac's points for each of the other Mac's points, which follow this Mac's screen
  /// and the other's; nil before a display shows.
  var typingSizes: PaneTyping.Sizes? {
    guard let display, display.pointWidth > 0, let actualSize else {
      return nil
    }
    let points = CGFloat(Int(display.pointWidth))
    let fit = PictureFit.frame(display: picture.shape, in: scroller.contentSize).width / points
    return PaneTyping.Sizes(fit: fit, actual: actualSize.width / points)
  }

  /// The other Mac's focus as it is now, heard only while the pane wants it: its caret is kept in sight at 100% while
  /// the person types. One heard while another display is on its way is kept until that display's first picture draws,
  /// once the other Mac has started it, so the focus it tells as it starts is never lost; one before is let be.
  ///
  /// - Parameter focus: The focus.
  func heard(_ focus: Focus) {
    guard focusTold else {
      return
    }
    guard placesInput() else {
      if startedAsked() {
        heldFocus = focus
      }
      return
    }
    heldFocus = nil
    act(typing.heard(focus, at: elapsed(), in: typingRoom))
  }

  /// Follows what the person does that typing hears: each key typed, each press on the picture that went, the view
  /// moved by their own hand, as the picture glides at its edge or its scroll bars are dragged, the other Mac scrolled,
  /// and input starting or stopping reaching it.
  func followTyping() {
    input.typed = { [weak self] in
      self?.typed()
    }
    input.routed = { [weak self] in
      self?.routed()
    }
    picture.onClick = { [weak self] place in
      guard let self, placesInput() else {
        return
      }
      typing.clicked(place, at: elapsed())
    }
    picture.onHandMove = { [weak self] in
      self?.handMoved()
    }
    // A glide moves what shows as a hand does: the other Mac is asked as ``MoveAsk`` says, and for what shows once it
    // stops.
    picture.onGlide = { [weak self] gliding in
      if gliding {
        self?.zooms.handMoves = true
      } else {
        self?.viewRests()
      }
    }
    picture.onScrollThere = { [weak self] in
      self?.caretScroll.stop()
      self?.typing.scrolledThere()
    }
    let names = [
      NSScrollView.willStartLiveScrollNotification,
      NSScrollView.didLiveScrollNotification,
      NSScrollView.didEndLiveScrollNotification,
    ]
    for name in names {
      NotificationCenter.default.addObserver(self, selector: #selector(liveScrolled), name: name, object: scroller)
    }
  }

  /// A visit begins: nothing typed before counts, nothing moves, no Fit waits to come back, and the visit is told
  /// whether focus is wanted.
  func typingStartsOver() {
    typing = PaneTyping()
    caretScroll.stop()
    heldFocus = nil
    fitWaits = false
    fitting?.cancel()
    fitting = nil
    scaleTurn &+= 1
    tellFocus()
  }

  /// Another display shows, or the picture goes: a zoom to type comes back to Fit at once, for the visit, which shows
  /// the next picture at it, and nothing of the display before is followed.
  ///
  /// - Returns: Whether Fit comes back, which the pane then shows.
  func typingDisplayChanged() -> Bool {
    caretScroll.stop()
    heldFocus = nil
    scaleTurn &+= 1
    let back = typing.displayChanged() == .fit || fitWaits
    fitWaits = false
    if back {
      events.keepScale(.fit)
    }
    return back
  }

  /// The person chose to control or to watch, as Watch · Control shows it, which a pause leaves as it was: taken, a
  /// zoom to type may come again; given back, one comes back to Fit, once the visit has drawn the chrome that says so,
  /// and nothing of the typing before is kept.
  ///
  /// - Parameter wasChosen: Whether the person chose to control before.
  func controlMoved(from wasChosen: Bool) {
    let chosen = chrome?.chosen == .controlling
    if chosen, !wasChosen {
      typing.controlTaken()
    } else if wasChosen, !chosen {
      caretScroll.stop()
      heldFocus = nil
      if typing.controlEnded() == .fit {
        fitWaits = true
      }
    }
  }

  /// Comes back to Fit where a zoom to type waits to, once the visit shows a picture it can change: the visit is
  /// drawing its chrome now, so it is asked on the next turn, and a choice or a visit meanwhile asks nothing. Refused,
  /// as while it reconnects, it waits for the next chrome.
  func comeBackToFit() {
    guard fitWaits, fitting == nil, let chrome, chrome.hasPicture, !chrome.dimmed else {
      return
    }
    let turn = scaleTurn
    // Unstructured: the visit is drawing its chrome now, which a change of Fit or 100% would draw again inside.
    fitting = Task { @MainActor [weak self] in
      guard let self else {
        return
      }
      fitting = nil
      guard fitWaits, scaleTurn == turn else {
        return
      }
      choose(.fit)
      if scale == .fit {
        fitWaits = false
      }
    }
  }

  /// Tells the visit whether the other Mac's focus is wanted, where that changed: while the person's input goes there
  /// at 100% or with Zoom to Type on. No longer wanted, the caret it told is forgotten.
  func tellFocus() {
    let wanted = PaneTyping.wantsFocus(typingRoom)
    guard wanted != focusTold else {
      return
    }
    focusTold = wanted
    if !wanted {
      typing.focusStopped()
      heldFocus = nil
    }
    focusWanted(wanted)
  }

  /// The visit drew its chrome: the display's first picture may have drawn, so a focus kept meanwhile is heard now.
  func fenceMayHaveOpened() {
    guard let held = heldFocus, placesInput() else {
      return
    }
    heldFocus = nil
    heard(held)
  }

  /// What shows of the picture changed size, as the window was resized or moved to a screen of another scale: what
  /// moves stops, and the caret followed is kept in sight from where it is in the room now.
  func roomChanged() {
    caretScroll.stop()
    act(typing.look(at: elapsed(), in: typingRoom))
  }

  /// Does what typing asks: 100% about a place, Fit again, or what shows moved to keep a box in sight.
  ///
  /// - Parameter step: What to do; nothing for none.
  func act(_ step: PaneTyping.Step?) {
    switch step {
    case .zoom(let place):
      choose(.actual)
      guard scale == .actual else {
        return
      }
      let origin = CaretClip.origin(about: place, shown: scroller.contentSize, picture: picture.frame.size)
      caretScroll.jump(to: origin)
    case .fit:
      choose(.fit)
    case .keep(let box):
      guard scale == .actual else {
        return
      }
      var shown = scroller.contentView.bounds
      shown.origin = caretScroll.target ?? shown.origin
      if let origin = CaretClip.origin(keeping: box, shown: shown, picture: picture.frame.size) {
        caretScroll.move(to: origin)
      }
    case nil:
      break
    }
  }

  // A key that is the person typing went to the other Mac. The pointer is read only where a zoom to type stands about
  // it.
  private func typed() {
    let step = typing.typed(at: elapsed(), in: typingRoom, fenced: !placesInput()) {
      typingSizes
    } pointer: {
      picture.pointerPlace
    }
    act(step)
  }

  // Input started or stopped reaching the other Mac, as the window became key or stopped being, something covered
  // the picture, another Space came or this Mac locked: while it doesn't, nothing moves by itself and focus isn't
  // asked for; control the person chose stays theirs.
  private func routed() {
    if !input.controlling {
      caretScroll.stop()
    }
    tellFocus()
  }

  // Fit or 100% chosen by the pane itself, through the visit, so the window's controls say it too.
  private func choose(_ scale: ViewerScale) {
    choosingScale = true
    events.event(.scale(scale))
    choosingScale = false
  }

  // The person moved what shows themselves: the caret isn't kept in sight until they type, and the move under way
  // stops where it is.
  private func handMoved() {
    caretScroll.stop()
    typing.handMoved()
  }

  // The person scrolls the view by hand: what follows the caret stops, and what the other Mac is asked for waits for
  // the scroll to end.
  @objc private func liveScrolled(_ notification: Notification) {
    guard notification.name != NSScrollView.didEndLiveScrollNotification else {
      viewRests()
      return
    }
    zooms.handMoves = true
    handMoved()
  }
}
