#if DEBUG
  extension PreviewStates {
    /// Help › Gestures, in the words iOS shows in English, open on the way fingers point on the sample's device.
    static var gestures: GestureListState {
      GestureListState(
        title: "Gestures",
        close: "Close",
        trackpad: GestureWayState(
          name: "Trackpad",
          groups: [
            GestureGroupState(
              title: "On the pad",
              rows: [
                .init(want: "Move", fingers: "Slide"),
                .init(want: "Click", fingers: "Tap"),
                .init(want: "Right Click", fingers: "Tap with two fingers"),
                .init(want: "Drag", fingers: "Touch and hold, then move"),
                .init(want: "Scroll", fingers: "Slide two fingers"),
              ]
            ),
            GestureGroupState(title: "On the screen", rows: gesturesWithMoreFingers),
            gesturesInFullScreen,
          ],
          lesson: lessonAgain,
          notes: [
            SampleDevice.current.padPicture,
            "A tap in the pad’s corner is a right click too.",
            """
            To drag farther, tap, then touch again, pause and move. Lift and touch again within a moment to keep \
            dragging; tap to drop, or lift and wait.
            """,
          ] + gestureNotes
        ),
        touch: GestureWayState(
          name: "Touch",
          groups: [
            GestureGroupState(
              title: "With one finger",
              rows: [
                .init(want: "Click", fingers: "Tap"),
                .init(want: "Right Click", fingers: "Touch and hold, then lift"),
                .init(want: "Drag", fingers: "Touch and hold, then move"),
                .init(want: "Scroll", fingers: "Slide"),
              ]
            ),
            GestureGroupState(
              title: "With more fingers",
              rows: [.init(want: "Move a Zoomed Picture", fingers: "Slide two fingers")] + gesturesWithMoreFingers
            ),
            gesturesInFullScreen,
          ],
          notes: ["A tap with two fingers is a right click too."] + gestureNotes
        ),
        opensOnTouch: !SampleDevice.current.trackpad
      )
    }

    // What two and three fingers do in either way of pointing.
    private static let gesturesWithMoreFingers: [GestureGroupState.Row] = [
      .init(want: "Zoom", fingers: "Pinch"),
      .init(want: "Look Up a Word", fingers: "Tap with three fingers"),
      .init(want: "Switch Desktops", fingers: "Three fingers sideways"),
      .init(want: "Mission Control", fingers: "Three fingers up"),
      .init(want: "App’s Windows", fingers: "Three fingers down"),
      .init(want: "Notification Center", fingers: "Two fingers from the picture’s right edge"),
    ]

    // What one finger does at the sides while the picture fills the glass.
    private static let gesturesInFullScreen = GestureGroupState(
      title: "In full screen",
      rows: [
        .init(want: "Actions and tools", fingers: "One finger in from the right"),
        .init(want: "Keys", fingers: "One finger in from the left"),
        .init(want: "Put Them Away", fingers: "Touch the picture"),
        .init(want: "Exit Full Screen", fingers: "Pinch in, or tap the round button at the side"),
      ]
    )

    // What the glass doesn't do and the ways round it, at each way's end.
    private static let gestureNotes = [
      "Not on the glass: Force Click, rotate, and pinching inside an app. Use ⌘+ and ⌘− to zoom an app.",
      """
      Desktops and Mission Control use the Mac’s ⌃ and arrow shortcuts. If you turned those off on the Mac, these \
      swipes may move a window instead.
      """,
      "With Zoom on in Accessibility, three-finger double taps and drags belong to Zoom.",
      """
      On a keyboard, ⌘/ takes control and gives it back. While you’re in control, every other key goes to the other \
      device. The menu named for it, or All Keys in the keys row, sends the keys this device keeps, like ⌘Q and ⌘H.
      """,
      "On a trackpad, hold ⌃ and swipe two fingers for the desktops, Mission Control and the app’s windows.",
      "On a keyboard, ⌥Tab switches apps on the other device and ⌥Space opens Spotlight.",
    ]

    /// The way to the trackpad's lesson again, in the words iOS shows in English.
    static let lessonAgain = LessonAgainState(
      again: "Play the Trackpad Lesson",
      footnote: "It plays on the trackpad the next time you control a device with it."
    )

    /// The Mac's picture while controlling, with Help › Gestures over it.
    static var mobileWithGestures: MobileMainState {
      variant(mobileKeys(keyRow)) { $0.gestures = gestures }
    }

    /// The tip about the Mac trackpad's gestures in the control note's place, once ever.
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

    /// Notification Center didn't work there, so its gesture did nothing: said once a visit.
    static var mobileActionOff: MobileMainState {
      var state = mobileKeys(keyRow)
      state.picture?.chrome.note = """
        Notification Center didn’t work on Everly’s MacBook Pro. If Everly’s MacBook Pro is a Mac, check the shortcut \
        in its System Settings, under Keyboard Shortcuts.
        """
      return state
    }

    /// The Mac's picture while watching, after a tap on it: the line at its foot says to tap Control, with no key.
    static var mobileTouchHint: MobileMainState {
      let hint = ControlHintState(keys: nil, words: "Tap Control to use Everly’s MacBook Pro", visit: 1, plays: 1)
      return mobileShowing(MobilePictureState(shape: displayShape, chrome: mobileWatched, hint: hint))
    }
  }
#endif
