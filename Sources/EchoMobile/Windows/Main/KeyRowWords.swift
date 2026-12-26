import EchoFront
import EchoLink
import EchoUI
import Foundation

/// The keys row's tips and the typing strip's words. The keys' own words are ``KeyRowKeyWords``.
nonisolated enum KeyRowWords {
  static let scrollTip = String(
    localized: "Swipe the keys for more.",
    comment: "Keys row: the tip, shown once, that the keys in the middle of the row scroll sideways"
  )

  static let arrowsTip = String(
    localized: "Slide from the arrows to press one. Keep holding to repeat it.",
    comment: "Keys row: the tip, shown once, when the arrows' key was tapped, which presses none of them"
  )

  static let pasteTip = String(
    localized: "Set Paste from Other Apps to Allow in Settings › Echo.",
    comment: "Keys row: the tip the first time Paste is used; Settings › Echo is Echo's page in the system's Settings"
  )

  static let pasteTipTitle = String(
    localized: "Paste without being asked",
    comment: "Keys row: the title of the tip the first time Paste is used, over how to stop iOS asking each time"
  )

  static let notSent = String(
    localized: "Not sent",
    comment: "Keys row: the title of the tip when a letter typed wasn't sent, over why"
  )

  static let closeTip = String(
    localized: "Close",
    comment: "Keys row, VoiceOver: the ✕ of a tip, which puts it away"
  )

  static let openSettings = String(
    localized: "Open Settings",
    comment: "Keys row: the paste tip's button, which opens Echo's page in the system's Settings"
  )

  static func pasteFrom(_ mac: String) -> String {
    String(
      localized: "Paste What \(mac) Copied",
      comment: "Keys row: the button of the tip when Paste sent nothing, which pastes what the Mac's clipboard holds"
    )
  }

  static func pasteAfterKept(_ mac: String) -> String {
    String(
      localized: "What you typed just before may not have reached \(mac). Check, then paste again.",
      comment: "Keys row: under \"Not pasted\", when Paste would go where the typing before it never arrived"
    )
  }

  /// The tip when a character typed wasn't sent, as with the modifiers on it would lock the Mac or log out of it.
  ///
  /// - Parameters:
  ///   - cut: What it would have done.
  ///   - keys: The modifiers on, as macOS writes them: "⌃⌘".
  ///   - mac: The Mac's name.
  /// - Returns: The tip's words.
  static func cutOff(_ cut: CutOff, keys: String, mac: String) -> String {
    switch cut {
    case .locks:
      String(
        localized: "With \(keys) on, this would lock \(mac)'s screen.",
        comment: "Keys row: the tip when a letter typed wasn't sent, as with these modifiers on it locks the Mac"
      )
    case .logsOut:
      String(
        localized: "With \(keys) on, this would log out of \(mac).",
        comment: "Keys row: the tip when a letter typed wasn't sent, as with these modifiers on it logs out of the Mac"
      )
    }
  }

  static let typingMode = String(localized: "Typing", comment: "Typing strip, VoiceOver: the choice of Live or Line")

  static let live = String(
    localized: "Live",
    comment: "Typing strip: each key goes to the Mac as it is typed"
  )

  static let line = String(
    localized: "Line",
    comment: "Typing strip: a line is written on this device, with corrections, and inserted on the Mac when asked"
  )

  static let insert = String(
    localized: "Insert",
    comment: "Typing row, VoiceOver: the ↑ circle, which puts the line or spoken words in on the Mac, with no Return"
  )

  static let insertAndReturn = String(
    localized: "Insert and Return",
    comment: "Typing row, VoiceOver: the ↩ circle, which puts the line or the spoken words in on the Mac, then Return"
  )

  static let insertHere = String(
    localized: "Insert Here",
    comment: "Typing strip, Line: puts the line in where the Mac's focus is now, which may have changed"
  )

  static let insertHereAndReturn = String(
    localized: "Insert Here and Return",
    comment: "Typing strip, Line: puts the line in where the Mac's focus is now, then presses Return"
  )

  /// What the line says while nothing is written in it.
  ///
  /// - Parameter name: The Mac's name.
  /// - Returns: The words.
  static func linePlaceholder(_ name: String) -> String {
    String(
      localized: "Line for \(name)",
      comment: "Typing strip, Line: shown while nothing is written yet; the name is the Mac's"
    )
  }

  static let typingPaused = String(
    localized: "The picture is paused. What you type waits here.",
    comment: "Typing strip: the note while the picture is paused, so typed text waits there rather than being lost"
  )

  /// Why the strip's text can't be sent as it is, and what to do.
  static func draftProblem(_ problem: TextSending.Problem) -> String {
    switch problem {
    case .lineBreak:
      String(
        localized: "Remove the line break ↵ to send. It would press Return partway.",
        comment: "Typing strip: the note when the text holds a line break, shown as ↵ in the text"
      )
    case .tab:
      String(
        localized: "Remove the tab ⇥ to send. It would press Tab partway.",
        comment: "Typing strip: the note when the text holds a tab, shown as ⇥ in the text"
      )
    case .picture:
      String(
        localized: "Remove the picture to send this as text.",
        comment: "Typing strip: the note when the text holds an image, which can't go as text"
      )
    case .unsendable:
      String(
        localized: "Remove the character that can't be sent to send the rest.",
        comment: "Typing strip: the note when the text holds a control character or one too long to send"
      )
    }
  }

  static func typedMoved(_ name: String) -> String {
    String(
      localized: "Where this goes on \(name) may have changed. Check before you send it.",
      comment: "Typing strip: the note when the Mac's focus moved since the text was typed; the name is the Mac's"
    )
  }

  static func typedHidden(_ name: String) -> String {
    String(
      localized: "Your typing is hidden while \(name) asks for a password, and won't go there.",
      comment: "Typing strip: the note while the Mac's field is a password field; the name is the Mac's"
    )
  }

  static func passwordCut(_ name: String) -> String {
    String(
      localized: "Some of what you typed may not have reached \(name). Clear the password there and type it again.",
      comment: "Typing strip: the note when a pause may have kept some of a password from going; the name is the Mac's"
    )
  }

  static func mayNotHaveReached(_ name: String) -> String {
    String(
      localized: "May not have reached \(name)",
      comment: "Typing strip: over lines sent just before a pause or typed over it; the name is the Mac's"
    )
  }

  static let notSentYet = String(
    localized: "Not sent yet",
    comment: "Typing strip: over what is typed while the picture is paused, which goes by itself once it is back"
  )

  static let mayBePassword = String(
    localized: "Hidden, as it may be a password",
    comment: "Typing strip, VoiceOver: read in place of typed text that shows as dots, as it may be a password"
  )

  static func restMayBePassword(after text: String) -> String {
    String(
      localized: "\(text), the rest hidden, as it may be a password",
      comment: "Typing strip, VoiceOver: read for typed text whose end shows as dots, as it may be a password"
    )
  }

  static let returnAskedFor = String(
    localized: "Return was asked for too.",
    comment: "Typing strip, VoiceOver: after a line that may not have reached the Mac, where a ↩ shows it"
  )

  static let bringsBack = String(
    localized: "Brings it back to edit.",
    comment: "Typing strip, VoiceOver: what a tap on a line that may not have reached the Mac does"
  )

  static let comesBackNext = String(
    localized: "Comes back next",
    comment: "Typing strip: over the line that was being written, while one that may not have arrived is edited first"
  )

  static let discard = String(
    localized: "Discard",
    comment: "Typing row: lets the words waiting there, or text that may not have reached the Mac, go, sent nowhere"
  )
}
