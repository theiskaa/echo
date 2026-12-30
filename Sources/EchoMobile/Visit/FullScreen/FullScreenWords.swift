import EchoFront
import EchoUI
import Foundation

/// The words of full screen on iOS: the note that says how it works the first time, by what the person has each side
/// bring. Settings' are ``MobileSettingsWords``'.
nonisolated enum FullScreenWords {
  /// How it works.
  ///
  /// - Parameters:
  ///   - choice: What each side brings.
  ///   - controls: Whether the person controls the Mac; while they watch, either side brings Take Control.
  /// - Returns: The note.
  static func how(_ choice: FullScreenChoice, controls: Bool) -> NoteCardState {
    let ways = controls ? sides(choice) : [watching]
    let words = ways + [leaving]
    return NoteCardState(title: title, words: words.joined(separator: " "), action: gotIt)
  }

  // What each side brings, the trailing one first, where most thumbs are; one sentence where both bring something.
  private static func sides(_ choice: FullScreenChoice) -> [String] {
    let (right, left) = (name(choice.trailing), name(choice.leading))
    return switch (right, left) {
    case (let right?, let left?):
      [
        String(
          localized: "Slide a finger in from the right for \(right), from the left for \(left).",
          comment: "Full screen, the first time: what each side of the screen brings, such as Actions and keys"
        )
      ]
    case (let right?, nil):
      [
        String(
          localized: "Slide a finger in from the right for \(right).",
          comment: "Full screen, the first time: what the right side of the screen brings, such as Actions"
        )
      ]
    case (nil, let left?):
      [
        String(
          localized: "Slide a finger in from the left for \(left).",
          comment: "Full screen, the first time: what the left side of the screen brings, such as keys"
        )
      ]
    case (nil, nil): []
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
    localized: "Everything waits at the sides",
    comment: "Full screen, the first time: the title of the note that says how to bring the controls in"
  )

  private static let watching = String(
    localized: "Slide a finger in from a side to take control.",
    comment: "Full screen, the first time, while only watching the other Mac"
  )

  private static let leaving = String(
    localized: "The round button leaves full screen.",
    comment: "Full screen, the first time: the round button that comes in from the side"
  )

  private static let gotIt = String(localized: "Got It", comment: "Full screen, the first time: puts the note away")
}
