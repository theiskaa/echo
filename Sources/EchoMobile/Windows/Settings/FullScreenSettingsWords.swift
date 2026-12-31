import EchoFront
import EchoUI
import Foundation

/// The words of Settings › Full Screen on iOS, and of full screen's gestures in Help, which name the sides' choices the
/// same.
nonisolated enum FullScreenSettingsWords {
  static let sides = String(
    localized: "Slide in from",
    comment: "Settings › Full Screen: the group over what a finger slid in from the right and from the left brings"
  )
  static let right = String(
    localized: "The right",
    comment: "Settings › Full Screen, under “Slide in from”: what a finger slid in from the right brings, a menu"
  )
  static let left = String(
    localized: "The left",
    comment: "Settings › Full Screen, under “Slide in from”: what a finger slid in from the left brings, a menu"
  )
  static let handles = String(
    localized: "Show Handles",
    comment: "Settings › Full Screen, under “Slide in from”: the switch for the small handle that stands at each side"
  )
  static let sidesFootnote = String(
    localized: "The top and bottom edges stay the other device’s, for what it has there.",
    comment: "Settings › Full Screen: under what each side brings, with no handles there"
  )
  static let handlesFootnote = String(
    localized: "Tap a handle, or slide a finger in. The top and bottom edges stay the other device’s.",
    comment: "Settings › Full Screen: under what each side brings"
  )
  static let tools = String(
    localized: "Actions and tools",
    comment: "Settings › Full Screen: a side’s choice that brings Actions, the microphone, More, arrows and keyboard"
  )
  static let nothing = String(
    localized: "The other device’s edge",
    comment: "Settings › Full Screen: a side’s choice that brings nothing, so a finger there is on the Mac as anywhere"
  )
  static let keys = String(
    localized: "Keys",
    comment: "Settings › Full Screen: a side’s choice that brings the person’s keys"
  )
  static let comes = String(
    localized: "What comes in",
    comment: "Settings › Full Screen: the group over the keys that slide in and when they go away"
  )
  static let goes = String(
    localized: "Goes away",
    comment: "Settings › Full Screen: when what slid in goes away, a menu"
  )
  static let goesAtTouch = String(
    localized: "When I touch the picture",
    comment: "Settings › Full Screen: Goes away’s choice: as a finger touches the Mac’s picture"
  )
  static let goesAfterRest = String(
    localized: "After 4 seconds",
    comment: "Settings › Full Screen: Goes away’s choice: once nothing on it is used for 4 seconds"
  )
  static let goesBySlide = String(
    localized: "When I slide it back",
    comment: "Settings › Full Screen: Goes away’s choice: only as the person slides it back out"
  )
  static let moves = String(
    localized: "Moves",
    comment: "Settings › Full Screen, under “Picture”: what moves it to the rest of the Mac’s screen, a menu"
  )
  static let movesNearEdge = String(
    localized: "Near an edge",
    comment: "Settings › Full Screen: Moves’ choice: as the pointer nears an edge of the screen"
  )
  static let movesWithPointer = String(
    localized: "With the pointer",
    comment: "Settings › Full Screen: Moves’ choice: with every move of the pointer"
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

  /// What a side brings.
  ///
  /// - Parameter brings: The side's choice.
  /// - Returns: Its name.
  static func name(_ brings: FullScreenBrings) -> String {
    switch brings {
    case .tools: tools
    case .keys: keys
    case .keyboard: SettingsSection.keyboard.title
    case .talk: KeyRowKeyWords.talk
    case .nothing: nothing
    }
  }
}
