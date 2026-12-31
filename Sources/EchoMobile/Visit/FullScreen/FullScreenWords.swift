import EchoFront
import EchoUI
import Foundation

/// The words of full screen on iOS: the note that says how it works the first time, while what the sides bring stands
/// beside it, so it only says how that comes back; what a side does and never shows, it names. Settings' are
/// ``FullScreenSettingsWords``'.
nonisolated enum FullScreenWords {
  /// How it works.
  ///
  /// - Parameters:
  ///   - choice: What each side brings.
  ///   - controls: Whether the person controls the Mac; while they watch, either side brings Take Control.
  ///   - stays: Whether what the sides bring stays there, as with VoiceOver.
  /// - Returns: The note.
  static func how(_ choice: FullScreenChoice, controls: Bool, stays: Bool) -> NoteCardState {
    guard !stays else {
      return NoteCardState(title: staying, words: leaving, action: gotIt)
    }
    let back = choice.handles ? tapping : sliding
    let words = [controls && choice.bringsUnseen ? sides(choice) : back, leaving].compactMap(\.self)
    return NoteCardState(title: title, words: words.joined(separator: " "), action: gotIt)
  }

  // What each side brings, the trailing one first, where most thumbs are; one sentence where both bring something.
  private static func sides(_ choice: FullScreenChoice) -> String? {
    let (right, left) = (name(choice.trailing), name(choice.leading))
    return switch (right, left) {
    case (let right?, let left?):
      String(
        localized: "Slide a finger in from the right for \(right), from the left for \(left).",
        comment: "Full screen, the first time: what each side of the screen brings, such as Actions and keys"
      )
    case (let right?, nil):
      String(
        localized: "Slide a finger in from the right for \(right).",
        comment: "Full screen, the first time: what the right side of the screen brings, such as Actions"
      )
    case (nil, let left?):
      String(
        localized: "Slide a finger in from the left for \(left).",
        comment: "Full screen, the first time: what the left side of the screen brings, such as keys"
      )
    case (nil, nil): nil
    }
  }

  private static func name(_ brings: FullScreenBrings) -> String? {
    switch brings {
    case .tools: PaletteWords.title
    case .keys: String(localized: "keys", comment: "Full screen, the first time: from the left for keys")
    case .keyboard:
      String(localized: "the keyboard", comment: "Full screen, the first time: from the left for the keyboard")
    case .talk: String(localized: "talking", comment: "Full screen, the first time: from the left for talking")
    case .nothing: nil
    }
  }

  private static let title = String(
    localized: "These hide at the sides",
    comment: "Full screen, the first time: the title of the note between the controls, which slide away after it"
  )

  private static let staying = String(
    localized: "These stay at the sides",
    comment: "Full screen, the first time, with VoiceOver: the title of the note between the controls"
  )

  private static let tapping = String(
    localized: "To bring them back, tap the small handle there.",
    comment: "Full screen, the first time: the handle that stands at a side of the screen once the controls slid away"
  )

  private static let sliding = String(
    localized: "To bring them back, slide a finger in from there.",
    comment: "Full screen, the first time: a finger from the side of the screen the controls slid away to"
  )

  private static let leaving = String(
    localized: "To leave full screen, pinch in, or tap the round button.",
    comment: "Full screen, the first time: two fingers pinched together, or the round button that comes in at the side"
  )

  private static let gotIt = String(localized: "Got It", comment: "Full screen, the first time: puts the note away")
}
