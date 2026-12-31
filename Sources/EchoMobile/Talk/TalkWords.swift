import Foundation

/// The words of talking to type: how to send what was said, what VoiceOver reads for its keys, and the tips.
nonisolated enum TalkWords {
  static let opening = String(
    localized: "Getting ready…",
    comment: "Talk to type: in the words' place until the microphone is open"
  )

  static let listening = String(
    localized: "Listening…",
    comment: "Talk to type: in the words' place until the first word is heard"
  )

  static func listening(in language: String) -> String {
    String(
      localized: "Listening in \(language)…",
      comment: "Talk to type: in the words' place, for a person with more than one language; the language's name"
    )
  }

  static let tap = String(
    localized: "Tap ✓ to send it, or a word to fix it",
    comment: "Talk to type: how to send what was said to the Mac, and how to change a word that was heard wrong first"
  )

  static let fix = String(
    localized: "Fix Words",
    comment: "Talk to type, VoiceOver: an action on the ✓ key, which brings what was said to the keyboard to change it"
  )

  static let send = String(
    localized: "Send",
    comment: "Talk to type, VoiceOver: the ✓ key, which sends what was said to the Mac"
  )

  static let sendAndReturn = String(
    localized: "Send and Return",
    comment: "Talk to type, VoiceOver: the ↩ key, which sends what was said to the Mac and presses Return"
  )

  static let readyTitle = String(
    localized: "You can talk now",
    comment: "Keys row: the title of the tip once this device can hear the person"
  )

  static let readyTip = String(
    localized: "Tap the microphone, talk, then tap ✓.",
    comment: "Keys row: the tip once this device can hear the person; ✓ is the key that sends what they said"
  )

  static let deniedTitle = String(
    localized: "Echo can’t hear you",
    comment: "Keys row: the title of the tip when Echo may not use the microphone"
  )

  static let deniedTip = String(
    localized: "Turn on Microphone in Settings › Echo, then try again.",
    comment: "Keys row: the tip when Echo may not use the microphone; that is Echo's page in the system's Settings"
  )

  static func fetchingTitle(_ language: String) -> String {
    String(
      localized: "Getting \(language) ready",
      comment: "Keys row: the title of the tip while a language is on its way to this device; the language's name"
    )
  }

  static let fetchingTip = String(
    localized: "Echo tells you when you can talk.",
    comment: "Keys row: the tip while a language is on its way to this device"
  )

  static func notFetchedTitle(_ language: String) -> String {
    String(
      localized: "\(language) isn’t ready",
      comment: "Keys row: the title of the tip when a language couldn't be put on this device; the language's name"
    )
  }

  static let notFetchedTip = String(
    localized: "Check your connection, then try again.",
    comment: "Keys row: the tip when a language couldn't be put on this device"
  )

  static let unsupportedTitle = String(
    localized: "Echo can’t type your language yet",
    comment: "Keys row: the title of the tip when this device can't hear any language the person prefers"
  )

  static let unsupportedTip = String(
    localized: "Try the microphone on the onscreen keyboard.",
    comment: "Keys row: the tip when this device can't hear any language the person prefers"
  )

  static let practisingTitle = String(
    localized: "Finish the practice first",
    comment: "Keys row: the title of the tip when the person would talk while they practise the trackpad"
  )

  static let practisingTip = String(
    localized: "Or tap Skip, then tap the microphone again.",
    comment: "Keys row: the tip when the person would talk while they practise the trackpad; Skip ends the practice"
  )

  static let passwordTitle = String(
    localized: "Not in a password field",
    comment: "Keys row: the title of the tip when the person would talk in a password field"
  )

  static let passwordTip = String(
    localized: "Type the password with the keyboard.",
    comment: "Keys row: the tip when the person would talk in a password field"
  )

  static let busyTitle = String(
    localized: "The microphone is in use",
    comment: "Keys row: the title of the tip when a call or another app has the microphone"
  )

  static let busyTip = String(
    localized: "End the call or recording, then try again.",
    comment: "Keys row: the tip when a call or another app has the microphone"
  )

  static let unheardTitle = String(
    localized: "Echo couldn’t listen",
    comment: "Keys row: the title of the tip when hearing the person failed for no reason they can see"
  )

  static let unheardTip = String(
    localized: "Try again in a moment.",
    comment: "Keys row: the tip when hearing the person failed for no reason they can see"
  )

  static let dictatingTitle = String(
    localized: "Dictation is on",
    comment: "Keys row: the title of the tip when the person talks to type while iOS's own dictation hears them"
  )

  static let dictatingTip = String(
    localized: "Turn it off, then try again.",
    comment: "Keys row: the tip when the person talks to type while iOS's own dictation hears them"
  )

  static let unfinishedTitle = String(
    localized: "Finish your line first",
    comment: "Keys row: the title of the tip when typed text waits as the person would talk"
  )

  static let unfinishedTip = String(
    localized: "Insert or discard it, or switch to Live, then try again.",
    comment: "Keys row: the tip when typed text waits; Live is the name of a choice over the keyboard"
  )

  static func sent(_ words: String) -> String {
    String(
      localized: "Sent: \(words)",
      comment: "Talk to type, VoiceOver: said once the words went to the Mac"
    )
  }
}
