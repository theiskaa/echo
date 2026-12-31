import EchoFront
import EchoUI
import Foundation

/// The words of full screen on iOS: the note that says how it works the first time, while both sides stand beside it,
/// so it only says how they come back, and what brings them. Settings' are ``FullScreenSettingsWords``'.
nonisolated enum FullScreenWords {
  /// How it works.
  ///
  /// - Parameters:
  ///   - handle: Whether a handle stands there to bring the sides.
  ///   - stays: Whether the sides stay there, as with VoiceOver.
  /// - Returns: The note.
  static func how(handle: Bool, stays: Bool) -> NoteCardState {
    guard !stays else {
      return NoteCardState(title: staying, words: leaving, action: gotIt)
    }
    let words = [handle ? tapping : sliding, leaving]
    return NoteCardState(title: title, words: words.joined(separator: " "), action: gotIt)
  }

  /// Bringing the sides, whatever they have: the handle's name, and what a finger slid in does.
  static let bring = String(
    localized: "Show Controls",
    comment:
      "Full screen: the small handle at one side, for VoiceOver, and in Help › Gestures, what a finger there does"
  )

  /// Moves the card of what the person says to the top of the screen.
  static let talkToTop = String(
    localized: "Move to Top",
    comment: "Full screen, for VoiceOver: moves the card with the words the person says to the top of the screen"
  )

  /// Moves it to the bottom.
  static let talkToBottom = String(
    localized: "Move to Bottom",
    comment: "Full screen, for VoiceOver: moves the card with the words the person says to the bottom of the screen"
  )

  /// What the grip at that card's corner changes.
  static let talkSize = String(
    localized: "Card Size",
    comment: "Full screen, for VoiceOver: the grip at the corner of the card with the words the person says"
  )

  private static let title = String(
    localized: "These hide at the sides",
    comment: "Full screen, the first time: the title of the note between the controls, which slide away after it"
  )

  private static let staying = String(
    localized: "These stay at the sides",
    comment: "Full screen, the first time, with VoiceOver: the title of the note between the controls"
  )

  private static let tapping = String(
    localized: "To bring them back, tap the small handle.",
    comment: "Full screen, the first time: the one handle, at a side of the screen, once the controls slid away"
  )

  private static let sliding = String(
    localized: "To bring them back, slide a finger in from either side.",
    comment: "Full screen, the first time: a finger from a side of the screen, which brings what both sides have"
  )

  private static let leaving = String(
    localized: "To leave full screen, pinch in, or tap the round button.",
    comment: "Full screen, the first time: two fingers pinched together, or the round button that comes in at the side"
  )

  private static let gotIt = String(localized: "Got It", comment: "Full screen, the first time: puts the note away")
}
