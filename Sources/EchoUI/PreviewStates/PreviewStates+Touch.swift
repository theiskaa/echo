#if DEBUG
  extension PreviewStates {
    /// Help › Gestures, in the words iOS shows in English.
    static let gestures = GestureListState(
      title: "Gestures",
      done: "Done",
      lines: [
        .init(symbol: "hand.tap", words: "Tap to click"),
        .init(symbol: "hand.draw", words: "In Touch mode, slide one finger to scroll"),
        .init(symbol: "hand.point.up", words: "In Touch mode, touch and hold, then lift, for a right click"),
        .init(symbol: "hand.point.up.left", words: "Touch and hold, then move, to drag; lifting drops"),
        .init(
          symbol: "hand.point.up.left.and.text",
          words: """
            In Trackpad mode, tap, then touch again, pause and move to drag farther. Lift and touch again within a \
            moment to keep dragging; tap to drop, or lift and wait
            """
        ),
        .init(symbol: "scroll", words: "In Trackpad mode, two fingers to scroll"),
        .init(
          symbol: "contextualmenu.and.cursorarrow",
          words: "Two-finger tap for a right click, or in Trackpad mode a tap in the pad's corner"
        ),
        .init(symbol: "hand.pinch", words: "Pinch to zoom the picture"),
        .init(
          symbol: "arrow.up.and.down.and.arrow.left.and.right",
          words: "In Touch mode, two fingers move a zoomed picture"
        ),
        .init(symbol: "character.book.closed", words: "Three-finger tap to look up a word"),
        .init(symbol: "rectangle.on.rectangle", words: "Three fingers sideways on the screen to switch desktops"),
        .init(
          symbol: "rectangle.3.group",
          words: "Three fingers up on the screen for Mission Control, down for the app's windows"
        ),
        .init(symbol: "bell.badge", words: "Two fingers in from the right edge for Notification Center"),
        .init(
          symbol: "rectangle.and.hand.point.up.left",
          words: """
            In Trackpad mode, a finger on the pad moves the pointer and a tap only clicks. On iPhone, and on iPad \
            held sideways, the picture works like the pad; on an upright iPad, a touch on the picture puts the \
            pointer there
            """
        ),
      ],
      notes: [
        "Not on the glass: Force Click, rotate, and pinching inside an app. Use ⌘+ and ⌘− to zoom an app.",
        """
        Desktops and Mission Control use the Mac's ⌃ and arrow shortcuts. If you turned those off on the Mac, these \
        swipes may move a window instead.
        """,
        "With Zoom on in Accessibility, three-finger double taps and drags belong to Zoom.",
        "On a trackpad, hold ⌃ and swipe two fingers for the desktops, Mission Control and the app's windows.",
        "On a keyboard, ⌥Tab switches apps on your Mac and ⌥Space opens Spotlight.",
      ],
      lesson: lessonAgain
    )

    /// The way to the trackpad's lesson again, in the words iOS shows in English.
    static let lessonAgain = LessonAgainState(
      title: "Trackpad Lesson",
      again: "Show Me Again",
      footnote: "It plays on the trackpad the next time you control a Mac with it."
    )

    /// Studio's picture while controlling, with Help › Gestures over it.
    static var mobileWithGestures: MobileMainState {
      var state = mobileKeys(keyRow)
      state.gestures = gestures
      return state
    }

    /// Studio's picture as control first begins by touch: the note says the taps go there, with no key.
    static var mobileTouchNote: MobileMainState {
      var state = mobileKeys(keyRow)
      state.picture?.chrome.controlNote = ControlNote(
        lead: "Your taps and typing go to Studio. Tap Watch to stop.",
        keys: nil,
        tail: nil
      )
      state.picture?.showsControlNote = true
      return state
    }

    /// The tip about the Mac trackpad's gestures in the control note's place, once ever, just after the note.
    static var mobileGestureTip: MobileMainState {
      var state = mobileKeys(keyRow)
      state.picture?.chrome.controlNote = ControlNote(
        lead: "Swipe three fingers on the screen to switch desktops, or up for Mission Control.",
        keys: nil,
        tail: nil
      )
      state.picture?.showsControlNote = true
      return state
    }

    /// Notification Center's shortcut is off on Studio, so its gesture did nothing there: said once a visit.
    static var mobileActionOff: MobileMainState {
      var state = mobileKeys(keyRow)
      state.picture?.chrome.note = """
        The shortcut for Notification Center is off on Studio. Turn it on in Keyboard Shortcuts, in Studio's System \
        Settings.
        """
      return state
    }

    /// Studio's picture while watching, after a tap on it: the line at its foot says to tap Control, with no key.
    static var mobileTouchHint: MobileMainState {
      let hint = ControlHintState(keys: nil, words: "Tap Control to use Studio", visit: 1, plays: 1)
      return mobileShowing(MobilePictureState(shape: displayShape, chrome: mobileWatched, hint: hint))
    }
  }
#endif
