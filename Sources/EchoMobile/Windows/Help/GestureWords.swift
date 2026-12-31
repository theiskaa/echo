import EchoFront
import Foundation

/// The words of Help › Gestures: the groups of each way of pointing's gestures, what a person wants and what their
/// fingers do for it, the longer ways, what the glass doesn't do, and the keyboard's and trackpad's ways to the swipes.
nonisolated enum GestureWords {
  static let title = String(localized: "Gestures", comment: "Help › Gestures: the sheet’s title")
  static let close = String(
    localized: "Close",
    comment: "Help › Gestures: what VoiceOver reads for the ✕ that closes the sheet"
  )
  static let playLesson = String(
    localized: "Play the Trackpad Lesson",
    comment: "Help › Gestures and Settings › Touch: plays the trackpad's short hands-on lesson again"
  )
  static let lessonFootnote = String(
    localized: "It plays on the trackpad the next time you control a device with it.",
    comment: "Help › Gestures and Settings › Touch: when the trackpad's lesson asked for again plays"
  )
  static let trackpadWay = String(
    localized: "Trackpad",
    comment: "Help › Gestures: the choice that shows Trackpad mode's gestures"
  )
  static let touchWay = String(
    localized: "Touch",
    comment: "Help › Gestures: the choice that shows Touch mode's gestures"
  )
  static let onPad = String(
    localized: "On the pad",
    comment: "Help › Gestures, Trackpad: the group of gestures made on the trackpad under the Mac's picture"
  )
  static let onScreen = String(
    localized: "On the screen",
    comment: "Help › Gestures, Trackpad: the group of gestures made anywhere on this device's screen"
  )
  static let oneFinger = String(
    localized: "With one finger",
    comment: "Help › Gestures, Touch: the group of gestures one finger makes on the Mac's picture"
  )
  static let moreFingers = String(
    localized: "With more fingers",
    comment: "Help › Gestures, Touch: the group of gestures two or three fingers make on the Mac's picture"
  )

  static let inFullScreen = String(
    localized: "In full screen",
    comment: "Help › Gestures: the group of gestures one finger makes while the Mac's picture fills the screen"
  )

  static let wantMove = String(localized: "Move", comment: "Help › Gestures: moving the Mac’s pointer")
  static let wantClick = String(localized: "Click", comment: "Help › Gestures: a click on the Mac")
  static let wantRightClick = String(localized: "Right Click", comment: "Help › Gestures: a right click on the Mac")
  static let wantDrag = String(localized: "Drag", comment: "Help › Gestures: dragging something on the Mac")
  static let wantScroll = String(localized: "Scroll", comment: "Help › Gestures: scrolling on the Mac")
  static let wantZoom = String(
    localized: "Zoom",
    comment: "Help › Gestures: making the Mac's picture larger or smaller here, by any amount"
  )
  static let wantMovePicture = String(
    localized: "Move a Zoomed Picture",
    comment: "Help › Gestures, Touch: moving the Mac's picture while it is zoomed past Fit"
  )
  static let wantLookUp = String(localized: "Look Up a Word", comment: "Help › Gestures: the Mac’s Look Up")
  static let wantDesktops = String(
    localized: "Switch Desktops",
    comment: "Help › Gestures: moving between the Mac's desktops"
  )
  static let wantMissionControl = String(
    localized: "Mission Control",
    comment: "Help › Gestures: the Mac's Mission Control"
  )
  static let wantAppWindows = String(
    localized: "App’s Windows",
    comment: "Help › Gestures: the Mac's App Exposé, every window of the app in front"
  )
  static let wantNotificationCenter = String(
    localized: "Notification Center",
    comment: "Help › Gestures: the Mac's Notification Center"
  )

  static let bySlide = String(localized: "Slide", comment: "Help › Gestures: what one finger does to move or scroll")
  static let byTap = String(localized: "Tap", comment: "Help › Gestures: what one finger does to click")
  static let byTwoFingerTap = String(
    localized: "Tap with two fingers",
    comment: "Help › Gestures, Trackpad: what fingers do for a right click"
  )
  static let byHoldThenLift = String(
    localized: "Touch and hold, then lift",
    comment: "Help › Gestures, Touch: what a finger does for a right click, held still and lifted"
  )
  static let byHoldThenMove = String(
    localized: "Touch and hold, then move",
    comment: "Help › Gestures: what a finger does to drag: a hold presses, and moving drags"
  )
  static let bySlideTwo = String(
    localized: "Slide two fingers",
    comment: "Help › Gestures: what fingers do to scroll in Trackpad mode, or to move a zoomed picture in Touch mode"
  )
  static let byPinch = String(localized: "Pinch", comment: "Help › Gestures: what fingers do to zoom the picture")
  static let byThreeFingerTap = String(
    localized: "Tap with three fingers",
    comment: "Help › Gestures: what fingers do to look up a word"
  )
  static let byThreeSideways = String(
    localized: "Three fingers sideways",
    comment: "Help › Gestures: what fingers do to switch desktops"
  )
  static let byThreeUp = String(
    localized: "Three fingers up",
    comment: "Help › Gestures: what fingers do for Mission Control"
  )
  static let byThreeDown = String(
    localized: "Three fingers down",
    comment: "Help › Gestures: what fingers do for the app's windows"
  )
  static let byTwoFromRight = String(
    localized: "Two fingers from the picture’s right edge",
    comment: "Help › Gestures: what fingers do for Notification Center, in from the right edge of the Mac's picture"
  )

  static let wantAway = String(
    localized: "Put Them Away",
    comment: "Help › Gestures, In full screen: sending the keys and tools that slid in from the sides out again"
  )
  static let bySide = String(
    localized: "One finger in from either side",
    comment: "Help › Gestures, In full screen: what brings the keys and tools, with the handle hidden"
  )
  static let bySideOrHandle = String(
    localized: "One finger in from either side, or tap the handle",
    comment: "Help › Gestures, In full screen: what brings the keys and tools"
  )
  static let byTouching = String(
    localized: "Touch the picture",
    comment: "Help › Gestures, In full screen: what puts the keys and tools away"
  )
  static let byResting = String(
    localized: "Leave them for 4 seconds",
    comment: "Help › Gestures, In full screen: what puts the keys and tools away, with After 4 seconds chosen"
  )
  static let bySlidingBack = String(
    localized: "One finger from beside them back out",
    comment: "Help › Gestures, In full screen: what puts the keys and tools away, with When I slide it back chosen"
  )
  static let byPinchOrButton = String(
    localized: "Pinch in, or tap the round button at the side",
    comment: "Help › Gestures, In full screen: how to leave it, by two fingers or the button that comes with the tools"
  )

  /// Where else Trackpad mode's pad reaches on this device: the Mac's picture on a phone, and on an iPad the picture
  /// while it is held sideways, where upright a touch on the picture places the pointer.
  static func padPicture(_ here: Here) -> String {
    switch here {
    case .mac, .iPad:
      String(
        localized: """
          Held sideways, the picture works like the pad too. Upright, a touch on the picture puts the pointer \
          there. Two fingers on the picture scroll what is under them.
          """,
        comment: """
          Help › Gestures on an iPad, Trackpad: the picture is part of the pad while the iPad is held sideways, and \
          places the pointer while it is upright; two fingers on it scroll what is under them, not at the pointer
          """
      )
    case .iPhone:
      String(
        localized: "The picture works like the pad too, but two fingers there scroll what is under them.",
        comment: """
          Help › Gestures on an iPhone, Trackpad: the picture is part of the pad, but two fingers on it scroll what is \
          under them, not at the pointer
          """
      )
    }
  }
  static let cornerRightClick = String(
    localized: "A tap in the pad’s corner is a right click too.",
    comment: "Help › Gestures, Trackpad: the pad's other way to a right click"
  )
  static let tapDrag = String(
    localized: """
      To drag farther, tap, then touch again, pause and move. Lift and touch again within a moment to keep \
      dragging; tap to drop, or lift and wait.
      """,
    comment: """
      Help › Gestures, Trackpad: the second way to drag: a tap, then a touch that rests and moves; a short grace \
      after a lift lets the finger come back, and a tap or the grace running out drops
      """
  )
  static let lockedDrag = String(
    localized: "To drag farther, lift and touch again. What you drag is held until you tap.",
    comment: "Help › Gestures, Trackpad, with Dragging set to drop on a tap: a drag stays held as the finger lifts"
  )
  static let twoFingerRightClick = String(
    localized: "A tap with two fingers is a right click too.",
    comment: "Help › Gestures, Touch: the other way to a right click"
  )
  static let talk = String(
    localized: """
      Tap the microphone in the row of keys and talk, then tap ✓ to send it. Tap a word to fix it first. Tap ↩ to \
      press Return too, or ✕ to throw it away.
      """,
    comment: "Help › Gestures: talking to type, with the keys row's microphone key; ✓, ↩ and ✕ are the keys it shows"
  )
  static let find = String(
    localized: """
      Tap Actions in the row of keys and start typing to find a window, an app or a menu command on the Mac, then tap \
      it.
      """,
    comment: "Help › Gestures: opening what is on the Mac by its name; “Actions” is the list the keys row opens"
  )
  static let notOnGlass = String(
    localized: "Not on the glass: Force Click, rotate, and pinching inside an app. Use ⌘+ and ⌘− to zoom an app.",
    comment: "Help › Gestures: the Mac trackpad's gestures the glass can't make, and the way round"
  )
  static let talkSize = String(
    localized: "Set how large your words show as you talk in Settings › Keyboard.",
    comment: "Help › Gestures: under how to talk, where the size of the words is set, on Echo's own page of Settings"
  )
  static let shortcuts = String(
    localized: """
      Desktops and Mission Control use the Mac’s ⌃ and arrow shortcuts. If you turned those off on the Mac, these \
      swipes may move a window instead.
      """,
    comment: "Help › Gestures: the three-finger swipes go as the Mac's own keyboard shortcuts"
  )
  static func keys(_ shortcut: String) -> String {
    String(
      localized: """
        On a keyboard, \(shortcut) takes control and gives it back. While you’re in control, every other key goes to \
        the other device. The menu named for it, or All Keys in the keys row, sends the keys this device keeps, like \
        ⌘Q and ⌘H.
        """,
      comment: "Help › Gestures: where keys go, the control shortcut first, and what sends the keys iOS keeps"
    )
  }
  static let switchApps = String(
    localized: "On a keyboard, ⌥Tab switches apps on the other device and ⌥Space opens Spotlight.",
    comment: "Help › Gestures: the keys that stand in for ⌘Tab and ⌘Space, which this device keeps for itself"
  )

  /// With a key chosen for Trackpad Swipes: how a trackpad makes the three-finger swipes.
  ///
  /// - Parameter key: The key's symbol, ⌃ or ⌥.
  /// - Returns: The note.
  static func trackpadSwipes(_ key: String) -> String {
    String(
      localized:
        "On a trackpad, hold \(key) and swipe two fingers for the desktops, Mission Control and the app’s windows.",
      comment: "Help › Gestures: the trackpad's way to the three-finger swipes; the key's symbol, ⌃ or ⌥"
    )
  }
  static let zoom = String(
    localized: "With Zoom on in Accessibility, three-finger double taps and drags belong to Zoom.",
    comment: "Help › Gestures: this device's own Zoom takes some three-finger gestures for itself"
  )
}
