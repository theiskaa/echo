import Foundation

/// The words of Help › Gestures: each gesture on the Mac's picture, what the glass doesn't do, and the keyboard's and
/// trackpad's ways to the swipes.
nonisolated enum GestureWords {
  static let title = String(localized: "Gestures", comment: "Help › Gestures: the sheet's title")
  static let close = String(
    localized: "Close",
    comment: "Help › Gestures: what VoiceOver reads for the ✕ that closes the sheet"
  )
  static let lessonTitle = String(
    localized: "Trackpad Lesson",
    comment: "Help › Gestures and Settings › Touch: the group over the button that plays the trackpad's lesson again"
  )
  static let lessonAgain = String(
    localized: "Show Me Again",
    comment: "Help › Gestures and Settings › Touch: plays the trackpad's short hands-on lesson again"
  )
  static let lessonFootnote = String(
    localized: "It plays on the trackpad the next time you control a Mac with it.",
    comment: "Help › Gestures and Settings › Touch: when the trackpad's lesson asked for again plays"
  )
  static let tap = String(localized: "Tap to click", comment: "Help › Gestures: a tap on the Mac's picture")
  static let hold = String(
    localized: "Touch and hold, then move, to drag; lifting drops",
    comment: "Help › Gestures: a hold on the Mac's picture presses, moving drags, and the finger lifting drops at once"
  )
  static let tapDrag = String(
    localized: """
      In Trackpad mode, tap, then touch again, pause and move to drag farther. Lift and touch again within a moment \
      to keep dragging; tap to drop, or lift and wait
      """,
    comment: """
      Help › Gestures: Trackpad mode's second way to drag: a tap, then a touch that rests and moves; a short grace \
      after a lift lets the finger come back, and a tap or the grace running out drops
      """
  )
  static let slide = String(
    localized: "In Touch mode, slide one finger to scroll",
    comment: "Help › Gestures: one finger sliding on the Mac's picture in Touch mode scrolls the Mac"
  )
  static let holdStill = String(
    localized: "In Touch mode, touch and hold, then lift, for a right click",
    comment: "Help › Gestures: a finger held still on the Mac's picture in Touch mode right-clicks as it lifts"
  )
  static let scroll = String(
    localized: "In Trackpad mode, two fingers to scroll",
    comment: "Help › Gestures: two fingers moving in Trackpad mode"
  )
  static let rightClick = String(
    localized: "Two-finger tap for a right click, or in Trackpad mode a tap in the pad's corner",
    comment: "Help › Gestures: a tap of two fingers on the Mac's picture, or of one in the trackpad's corner"
  )
  static let pan = String(
    localized: "In Touch mode, two fingers move a zoomed picture",
    comment: "Help › Gestures: two fingers moving on the Mac's picture zoomed past Fit in Touch mode"
  )
  static let pinch = String(
    localized: "Pinch to zoom the picture",
    comment: "Help › Gestures: a pinch switches the picture between Fit and Actual Size"
  )
  static let lookUp = String(
    localized: "Three-finger tap to look up a word",
    comment: "Help › Gestures: a tap of three fingers is the Mac's Look Up"
  )
  static let desktops = String(
    localized: "Three fingers sideways on the screen to switch desktops",
    comment: "Help › Gestures: three fingers sideways move between the Mac's desktops"
  )
  static let missionControl = String(
    localized: "Three fingers up on the screen for Mission Control, down for the app's windows",
    comment: "Help › Gestures: three fingers up or down on the Mac's picture"
  )
  static let notificationCenter = String(
    localized: "Two fingers in from the right edge for Notification Center",
    comment: "Help › Gestures: two fingers in from the picture's right edge"
  )
  static let trackpad = String(
    localized: """
      In Trackpad mode, a finger on the pad moves the pointer and a tap only clicks. On iPhone, and on iPad held \
      sideways, the picture works like the pad; on an upright iPad, a touch on the picture puts the pointer there
      """,
    comment: """
      Help › Gestures: how one finger points in Trackpad mode, which the View menu picks; the picture \
      is part of the pad on a phone and on an iPad held sideways, and places the pointer on an upright iPad
      """
  )
  static let notOnGlass = String(
    localized: "Not on the glass: Force Click, rotate, and pinching inside an app. Use ⌘+ and ⌘− to zoom an app.",
    comment: "Help › Gestures: the Mac trackpad's gestures the glass can't make, and the way round"
  )
  static let shortcuts = String(
    localized: """
      Desktops and Mission Control use the Mac's ⌃ and arrow shortcuts. If you turned those off on the Mac, these \
      swipes may move a window instead.
      """,
    comment: "Help › Gestures: the three-finger swipes go as the Mac's own keyboard shortcuts"
  )
  static func keys(_ shortcut: String) -> String {
    String(
      localized: """
        On a keyboard, \(shortcut) takes control and gives it back. While you control the Mac, every other key goes \
        to it. The menu named for the Mac sends the keys this device keeps, like ⌘Q and ⌘H.
        """,
      comment: "Help › Gestures: where keys go, the control shortcut first, and the menu that sends the keys iOS keeps"
    )
  }
  static let switchApps = String(
    localized: "On a keyboard, ⌥Tab switches apps on your Mac and ⌥Space opens Spotlight.",
    comment: "Help › Gestures: the keys that stand in for ⌘Tab and ⌘Space, which this device keeps for itself"
  )

  /// With a key chosen for Trackpad Swipes: how a trackpad makes the three-finger swipes.
  ///
  /// - Parameter key: The key's symbol, ⌃ or ⌥.
  /// - Returns: The note.
  static func trackpadSwipes(_ key: String) -> String {
    String(
      localized:
        "On a trackpad, hold \(key) and swipe two fingers for the desktops, Mission Control and the app's windows.",
      comment: "Help › Gestures: the trackpad's way to the three-finger swipes; the key's symbol, ⌃ or ⌥"
    )
  }
  static let zoom = String(
    localized: "With Zoom on in Accessibility, three-finger double taps and drags belong to Zoom.",
    comment: "Help › Gestures: this device's own Zoom takes some three-finger gestures for itself"
  )
}
