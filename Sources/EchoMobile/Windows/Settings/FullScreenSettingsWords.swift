import EchoFront
import EchoUI
import Foundation

/// The words of Settings › Full Screen on iOS.
nonisolated enum FullScreenSettingsWords {
  static let sides = String(
    localized: "At the sides",
    comment: "Settings › Full Screen: the group over the keys and tools at the two sides of the screen"
  )
  static let tools = String(
    localized: "Actions and tools",
    comment: "Settings › Full Screen: which side has Actions, the microphone, More, arrows and keyboard, a menu"
  )
  static let handle = String(
    localized: "Handle",
    comment: "Settings › Full Screen: where the one small handle that brings both sides stands, a menu"
  )
  static let onRight = String(
    localized: "On the right",
    comment: "Settings › Full Screen: the right side’s choice, of “Actions and tools” and of “Handle”"
  )
  static let onLeft = String(
    localized: "On the left",
    comment: "Settings › Full Screen: the left side’s choice, of “Actions and tools” and of “Handle”"
  )
  static let hidden = String(
    localized: "Hidden",
    comment: "Settings › Full Screen: Handle’s choice of none, so only a finger slid in from a side brings the sides"
  )
  static let handleFootnote = String(
    localized: "Tap the handle, or slide a finger in from either side, and both sides come in.",
    comment: "Settings › Full Screen: under where the handle stands"
  )
  static let slideFootnote = String(
    localized: "Slide a finger in from either side, and both sides come in.",
    comment: "Settings › Full Screen: under where the handle stands, with it hidden"
  )
  static let goes = String(
    localized: "Hide the sides",
    comment: "Settings › Full Screen: when the sides that came in go away, a menu"
  )
  static let goesAtTouch = String(
    localized: "When I touch the picture",
    comment: "Settings › Full Screen: Hide the sides’ choice: as a finger touches the Mac’s picture"
  )
  static let goesAfterRest = String(
    localized: "After 4 seconds",
    comment: "Settings › Full Screen: Hide the sides’ choice: once nothing on them is used for 4 seconds"
  )
  static let goesBySlide = String(
    localized: "When I slide them back",
    comment: "Settings › Full Screen: Hide the sides’ choice: only as the person slides them back out"
  )
  static let moves = String(
    localized: "Move the picture",
    comment: "Settings › Full Screen, under “Picture”: what moves it to the rest of the Mac’s screen, a menu"
  )
  static let movesNearEdge = String(
    localized: "Near an edge",
    comment: "Settings › Full Screen: Move the picture’s choice: as the pointer nears an edge of the screen"
  )
  static let movesWithPointer = String(
    localized: "With the pointer",
    comment: "Settings › Full Screen: Move the picture’s choice: with every move of the pointer"
  )
  static let opensFull = String(
    localized: "Open Devices in Full Screen",
    comment: "Settings › Full Screen: the switch that opens every device in full screen"
  )
  static let pictureFootnote = String(
    localized: "The other screen always fills this one. The rest of it comes as you point at it.",
    comment: "Settings › Full Screen: under how the picture moves"
  )
  static let teachAgain = String(
    localized: "Show How It Works Again",
    comment: "Settings › Full Screen: the row that shows the first time’s note about the sides again"
  )
  static let teachFootnote = String(
    localized: "You see it when a device fills the screen.",
    comment: "Settings › Full Screen: under Show How It Works Again, when it shows"
  )
}
