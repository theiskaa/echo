import Foundation

/// The words of Help › Gestures: each gesture on the Mac's picture, and what the glass doesn't do.
nonisolated enum GestureWords {
  static let title = String(localized: "Gestures", comment: "iPad: Help › Gestures, the sheet's title")
  static let done = String(localized: "Done", comment: "iPad: closes Help › Gestures")
  static let tap = String(localized: "Tap to click", comment: "iPad, Help › Gestures: a tap on the Mac's picture")
  static let hold = String(
    localized: "Touch and hold, then move, to drag",
    comment: "iPad, Help › Gestures: a hold on the Mac's picture presses, and moving drags"
  )
  static let scroll = String(
    localized: "Two fingers to scroll; sideways to go back a page",
    comment: "iPad, Help › Gestures: two fingers moving on the Mac's picture"
  )
  static let rightClick = String(
    localized: "Two-finger tap for a right click",
    comment: "iPad, Help › Gestures: a tap of two fingers on the Mac's picture"
  )
  static let pinch = String(
    localized: "Pinch to zoom the picture",
    comment: "iPad, Help › Gestures: a pinch switches the picture between Fit and Actual Size"
  )
  static let lookUp = String(
    localized: "Three-finger tap to look up a word",
    comment: "iPad, Help › Gestures: a tap of three fingers is the Mac's Look Up"
  )
  static let desktops = String(
    localized: "Three fingers sideways to switch desktops",
    comment: "iPad, Help › Gestures: three fingers sideways move between the Mac's desktops"
  )
  static let missionControl = String(
    localized: "Three fingers up for Mission Control, down for the app's windows",
    comment: "iPad, Help › Gestures: three fingers up or down on the Mac's picture"
  )
  static let notificationCenter = String(
    localized: "Two fingers in from the right edge for Notification Center",
    comment: "iPad, Help › Gestures: two fingers in from the picture's right edge"
  )
  static let trackpad = String(
    localized: "In Trackpad mode, one finger moves the pointer; tap, then touch and move, to drag",
    comment: "iPad, Help › Gestures: how one finger points in Trackpad mode, which the keys row's Pointing key picks"
  )
  static let notOnGlass = String(
    localized: "Not on the glass: Force Click, rotate, and pinching inside an app. Use ⌘+ and ⌘− to zoom an app.",
    comment: "iPad, Help › Gestures: the Mac trackpad's gestures the iPad's screen can't make, and the way round"
  )
  static let shortcuts = String(
    localized: """
      Desktops and Mission Control use the Mac's ⌃ and arrow shortcuts. If you turned those off on the Mac, these \
      swipes may move a window instead.
      """,
    comment: "iPad, Help › Gestures: the three-finger swipes go as the Mac's own keyboard shortcuts"
  )
  static let zoom = String(
    localized: "With Zoom on in Accessibility, three-finger double taps and drags belong to Zoom.",
    comment: "iPad, Help › Gestures: the iPad's own Zoom takes some three-finger gestures for itself"
  )
}
