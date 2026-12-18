#if DEBUG
  import SwiftUI

  extension PreviewStates {
    /// The size in pixels of a MacBook's own display, of a wide one, and of one turned upright.
    static let displayShape = CGSize(width: 2880, height: 1800)
    static let wideDisplayShape = CGSize(width: 3440, height: 1440)
    static let uprightDisplayShape = CGSize(width: 1440, height: 2560)

    /// A stand-in for the Mac's picture on iOS with no live stage over it, where the picture stands in its card's
    /// room, drawn as the stage draws the picture in the product (``SampleStandIn``).
    ///
    /// - Parameter picture: The sample's picture, which says whether its visit controls the Mac.
    /// - Returns: The stand-in.
    @MainActor
    static func mobileStandIn(for picture: MobilePictureState?) -> some View {
      wallpaper
        .modifier(
          SampleStandIn(
            controlling: picture?.chrome.mode == .controlling,
            padUnder: picture?.trackpadRoom == true
          )
        )
    }

    /// What a visit from iOS shows round Studio's picture: it watches, and nothing is drawn over the picture. Its
    /// control shortcut is iOS's.
    static var mobileWatched: ViewerChromeState {
      var chrome = mobileControlled
      chrome.status = "Watching"
      chrome.dot = .live
      chrome.mode = .watching
      chrome.modeHint = "Switches to Control  ⌘/"
      return chrome
    }

    /// What a visit from iOS shows round Studio's picture while the person controls it.
    static var mobileControlled: ViewerChromeState {
      var chrome = controlling
      chrome.showsStats = false
      chrome.statsLines = []
      chrome.controlNote.keys = "⌘ /"
      chrome.modeHint = "Switches to Watch  ⌘/"
      chrome.sound = SoundButtonState(look: .muted, label: "Hear Studio", value: "Off")
      return chrome
    }

    /// What stands in the keys row's place under Studio's picture while the person watches it, where the sample's row
    /// stands while controlling, with Actions where the sample's device holds it in the row.
    static var watchingBar: WatchingBarState {
      let row = keyRow
      return WatchingBarState(
        note: "Your touches stay here",
        take: "Take Control",
        cards: KeyRowCards(left: row.left, middle: row.middle, right: row.right, shortcuts: row.shortcuts),
        actions: SampleDevice.current.actionsKey ? "Actions" : nil
      )
    }

    /// Each step of the trackpad's lesson, in the words iOS shows in English.
    static let trackpadLessons: [TrackpadLessonState] = zip(
      PadGesture.allCases,
      [
        ("Slide one finger to move the pointer", "Slide to move"),
        ("Tap to click", "Tap to click"),
        ("Slide two fingers to scroll", "Two fingers to scroll"),
        ("Tap with two fingers to right-click", "Two-finger tap"),
        ("Tap, then touch again, pause and move to drag", "Tap, pause, move"),
        ("Lift and touch again quickly to keep dragging", "Lift, touch again"),
        ("Tap to drop", "Tap to drop"),
      ]
    )
    .map { gesture, words in
      TrackpadLessonState(
        gesture: gesture,
        line: words.0,
        short: words.1,
        note: "Just practice: only typing reaches Studio.",
        skip: "Skip",
        progress: "Step \(gesture.rawValue + 1) of \(PadGesture.allCases.count)"
      )
    }

    /// The line at the picture's foot after ⌘Tab went to this device.
    static let mobileSwitchHint = ControlHintState(keys: "⌥ ⇥", words: "switches apps on Studio", visit: 1, plays: 1)

    /// Studio's picture paused by a reconnect that has lasted: dimmed, under Reconnecting and what to check.
    static let mobilePaused = MobilePictureState(shape: displayShape, chrome: stillReconnecting)

    /// A picture in each shape a room may have to fit, and one before the Mac says its display.
    static let mobilePictures = [
      PreviewSample(name: "wide", state: MobilePictureState(shape: wideDisplayShape, chrome: mobileWatched)),
      PreviewSample(name: "upright", state: MobilePictureState(shape: uprightDisplayShape, chrome: mobileWatched)),
      PreviewSample(name: "unknown", state: MobilePictureState(shape: nil, chrome: mobileWatched)),
    ]

    /// Studio's picture under the bar, which says where the visit stands as the picture's chrome does and holds its
    /// controls, with the list of Macs away, and while the person watches, the watching bar at its room's foot.
    static func mobileShowing(_ picture: MobilePictureState) -> MobileMainState {
      let controls = picture.chrome
      var state = mobileHome
      state.stage = .picture
      state.isOnStage = true
      state.columns = .page
      state.bar = HeaderState(
        name: picture.chrome.name,
        status: picture.chrome.status,
        dot: picture.chrome.dot,
        controls: controls,
        leave: picture.chrome.trailing,
        pulse: 0
      )
      state.picture = picture
      // The room is a trackpad wherever the device points that way, watching or controlling, and while watching the
      // keys row stands dimmed in its place over the pad.
      state.picture?.trackpadRoom = SampleDevice.current.trackpad
      if picture.chrome.chosen == .watching, picture.chrome.canControl, picture.chrome.hasPicture {
        state.picture?.watching = watchingBar
        if SampleDevice.current.trackpad {
          state.keys = keyRowWatching
        }
      }
      state.windowItems = windowItems(keys: showKeys, sends: picture.chrome.mode == .controlling)
      let steady = picture.chrome.reconnecting == nil && !picture.chrome.dimmed
      let line = steady ? "\(picture.chrome.status) · this network" : picture.chrome.status
      return visiting(line, isDimmed: picture.chrome.dimmed, in: state)
    }

    /// What the bar's View menu holds after a visit's controls, as the sample's device has it: the keys row's two
    /// items, the way to point while controlling, and, with no menu bar, the keyboard's and Studio's own, in a View
    /// menu of their own two columns wide.
    static func windowItems(
      keys: String,
      keyboard: String? = nil,
      keyboardUp: Bool = false,
      sends: Bool
    ) -> WindowItemsState {
      // While controlling, the way to point switches to the other of the device's own.
      let other =
        SampleDevice.current.trackpad
        ? PointingItemState(title: "Use Touch", symbol: KeyRowSymbols.touchMode)
        : PointingItemState(title: "Use Trackpad", symbol: KeyRowSymbols.trackpadMode)
      let pointing = sends ? other : nil
      guard !SampleDevice.current.menuBar else {
        return WindowItemsState(
          keys: keys,
          customize: customizeKeys,
          pointing: pointing,
          palette: "Actions",
          back: "Back"
        )
      }
      let studio = MacItemsState(
        name: "Studio",
        symbol: MacIcon.macStudio.symbol,
        switchApps: "Switch Apps",
        spotlight: "Spotlight",
        commands: [
          .init(command: .find, title: "Find"), .init(command: .closeWindow, title: "Close Tab or Window"),
          .init(command: .hideApp, title: "Hide App"), .init(command: .quitApp, title: "Quit App"),
        ],
        sends: sends,
        reason: sends ? nil : "Take control to use these"
      )
      return WindowItemsState(
        keys: keys,
        customize: customizeKeys,
        keyboard: keyboard,
        keyboardUp: keyboardUp,
        pointing: pointing,
        mac: studio,
        ownMenu: true,
        palette: "Actions",
        back: "Back"
      )
    }

    /// Studio's picture while the person watches it, the watching bar at its room's foot.
    static var mobileWatching: MobileMainState {
      mobileShowing(MobilePictureState(shape: displayShape, chrome: mobileWatched))
    }

    /// Studio's picture as control begins, under the control note.
    static var mobileControlling: MobileMainState {
      var chrome = mobileControlled
      chrome.status = "Controlling"
      chrome.sound = SoundButtonState(look: .playing, label: "Mute Studio", value: "Playing")
      return mobileShowing(MobilePictureState(shape: displayShape, chrome: chrome, showsControlNote: true))
    }

    /// Studio's picture controlled in Trackpad mode while the drag lock holds a drag with no finger on the pad, which
    /// says so at its top.
    static var mobileTrackpadLocked: MobileMainState {
      var chrome = mobileControlled
      chrome.status = "Controlling"
      var picture = MobilePictureState(shape: displayShape, chrome: chrome)
      picture.trackpadRoom = true
      picture.padNote = "Dragging · Tap to drop"
      return mobileShowing(picture)
    }

    /// Studio's picture the first time it is controlled in Trackpad mode: a step of the trackpad's lesson on the pad,
    /// or over the picture where no pad has room for it.
    static func mobileTrackpadLesson(_ step: Int) -> MobileMainState {
      var chrome = mobileControlled
      chrome.status = "Controlling"
      var picture = MobilePictureState(shape: displayShape, chrome: chrome)
      picture.lesson = trackpadLessons[step]
      var state = mobileShowing(picture)
      state.picture?.trackpadRoom = true
      return state
    }

    /// Studio's picture while controlling, after ⌘Tab went to this device.
    static var mobileSwitchLine: MobileMainState {
      var chrome = mobileControlled
      chrome.status = "Controlling"
      return mobileShowing(MobilePictureState(shape: displayShape, chrome: chrome, hint: mobileSwitchHint))
    }

    /// Studio's picture while controlling, above the keys row at the foot of its room, as Show Keys asked, the card
    /// risen `lift` points, as it rises clear of a keyboard.
    static func mobileKeys(_ row: KeyRowState, lift: CGFloat = 0) -> MobileMainState {
      var chrome = mobileControlled
      chrome.status = "Controlling"
      var state = mobileShowing(MobilePictureState(shape: displayShape, chrome: chrome, lift: lift))
      state.keys = row
      state.windowItems?.keys = hideKeys
      return state
    }

    /// The bar's menu item that brings the keys row back, the one that hides it, and the one that opens Customize Keys.
    static let showKeys = "Show Keys"
    static let hideKeys = "Hide Keys"
    static let customizeKeys = "Customize Keys…"

    /// Studio's picture while controlling with Show Keys at Never and no hardware keyboard: no keys row, so the View
    /// menu brings Echo's keyboard up and puts it away, here with the keyboard up.
    static var mobileNeverKeyboard: MobileMainState {
      var state = mobileControlling
      state.windowItems = windowItems(keys: showKeys, keyboard: "Hide Keyboard", keyboardUp: true, sends: true)
      return state
    }

    /// Studio's picture while controlling with the keys row hidden: the View menu holds Show Keyboard, and, with no
    /// menu bar, Studio's own items.
    static var mobileViewMenu: MobileMainState {
      var state = mobileControlling
      state.windowItems = windowItems(keys: showKeys, keyboard: "Show Keyboard", sends: true)
      return state
    }

    /// Studio's picture while controlling with the keys row hidden, as with a hardware keyboard, just after a ⌘V that
    /// sent nothing: the note at its foot says why.
    static var mobilePasteMissedNote: MobileMainState {
      var state = mobileViewMenu
      state.picture?.chrome.note =
        "Its app marked the copy on this \(SampleDevice.current.name) private, so Echo doesn't send it."
      return state
    }

    /// Studio's picture paused by a reconnect while controlling: the keys row stays, dimmed, its keys sending nothing.
    static var mobileKeysPaused: MobileMainState {
      var chrome = stillReconnecting
      chrome.controlReturns = true
      var state = mobileShowing(MobilePictureState(shape: displayShape, chrome: chrome))
      state.keys = keyRowPaused
      return state
    }

    /// Studio's picture at 100%, where it has its whole room and scrolls in it.
    static var mobileActualSize: MobileMainState {
      var chrome = mobileWatched
      chrome.scale = .actual
      return mobileShowing(MobilePictureState(shape: nil, chrome: chrome))
    }

    /// Studio's picture at 100% while controlling: it has its whole room, the keys row over the room's foot, where the
    /// picture scrolls clear of it.
    static var mobileKeysActualSize: MobileMainState {
      var state = mobileKeys(keyRow)
      state.picture?.shape = nil
      state.picture?.chrome.scale = .actual
      return state
    }

    /// Studio's picture with the stats over it.
    static var mobileStats: MobileMainState {
      var chrome = mobileWatched
      chrome.showsStats = true
      chrome.statsLines = controlling.statsLines
      return mobileShowing(MobilePictureState(shape: displayShape, chrome: chrome))
    }

    /// Studio's picture with one display, so no display menu shows.
    static var mobileOneDisplay: MobileMainState {
      var chrome = mobileWatched
      chrome.displays = []
      chrome.shownDisplayName = nil
      return mobileShowing(MobilePictureState(shape: displayShape, chrome: chrome))
    }
  }
#endif
