import AppKit
import EchoFront
import EchoUI
import EchoWire

extension PicturePane {
  /// How the pane shows the picture now, as typing reads it: whether the person controls, Fit or 100% and the size of
  /// each in this Mac's points for each of the other Mac's points, which follow this Mac's screen and the other's,
  /// Zoom to Type, and where this Mac's pointer is.
  var typingRoom: PaneTyping.Room {
    var room = PaneTyping.Room(
      controlling: chrome?.mode == .controlling,
      scale: scale,
      zoomsToType: zoomsToType,
      pointer: picture.pointerPlace
    )
    guard let display, display.pointWidth > 0, display.pointHeight > 0 else {
      return room
    }
    let points = CGSize(width: Int(display.pointWidth), height: Int(display.pointHeight))
    room.points = points
    room.fit = PictureFit.frame(display: picture.shape, in: scroller.contentSize).width / points.width
    room.actual = actualSize.map { $0.width / points.width }
    return room
  }

  /// The other Mac's focus as it is now, while the pane wants it: its caret is kept in sight at 100% while the person
  /// types. A caret heard while another display is on its way may be of the display before, and is let be.
  ///
  /// - Parameter focus: The focus.
  func heard(_ focus: Focus) {
    act(typing.heard(focus, fenced: !placesInput(), at: elapsed(), in: typingRoom))
  }

  /// Follows what the person does that typing hears: each key typed, each press on the picture, and the view moved by
  /// their own hand, as the picture glides at its edge or its scroll bars are dragged.
  func followTyping() {
    input.typed = { [weak self] in
      guard let self else {
        return
      }
      act(typing.typed(at: elapsed(), in: typingRoom))
    }
    picture.onClick = { [weak self] place in
      guard let self else {
        return
      }
      typing.clicked(place, at: elapsed())
    }
    picture.onHandMove = { [weak self] in
      self?.handMoved()
    }
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(liveScrollStarted),
      name: NSScrollView.willStartLiveScrollNotification,
      object: scroller
    )
  }

  /// A visit begins or ends: nothing typed before counts, nothing moves, and the visit is told whether focus is wanted.
  func typingStartsOver() {
    typing = PaneTyping()
    caretScroll.stop()
    tellFocus()
  }

  /// The person took control or gave it back: given back, a zoom to type comes back to Fit, once the visit has drawn
  /// the chrome that says so; and the visit is told whether focus is wanted.
  ///
  /// - Parameter wasControlling: Whether the person controlled before.
  func controlMoved(from wasControlling: Bool) {
    if wasControlling, chrome?.mode != .controlling {
      let step = typing.controlEnded()
      // Unstructured: the visit is drawing its chrome now, which a change of Fit or 100% would draw again inside.
      Task { @MainActor [weak self] in
        self?.act(step)
      }
    }
    tellFocus()
  }

  /// Tells the visit whether the other Mac's focus is wanted, where that changed.
  func tellFocus() {
    let wanted = PaneTyping.wantsFocus(typingRoom)
    guard wanted != focusTold else {
      return
    }
    focusTold = wanted
    focusWanted(wanted)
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
    typing.handMoved(in: typingRoom)
  }

  @objc private func liveScrollStarted(_ notification: Notification) {
    handMoved()
  }
}
