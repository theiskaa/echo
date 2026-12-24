import Foundation

#if DEBUG
  import EchoViewer
#endif

/// The viewer's words for the speaker, at the picture's top right on a Mac and in the bar and its menu on iOS. `name`
/// is the other Mac's name.
extension ViewerWords {
  static func hearSound(_ name: String) -> String {
    String(
      localized: "Hear \(name)",
      comment: "Viewer: the speaker while muted, as VoiceOver and the pointer resting on it say"
    )
  }

  static func muteSound(_ name: String) -> String {
    String(
      localized: "Mute \(name)",
      comment: "Viewer: the speaker while the other Mac's sound plays, or is asked for"
    )
  }

  static func soundUnavailable(_ name: String) -> String {
    String(
      localized: "\(name)'s sound isn't available. Try again",
      comment: "Viewer: the speaker when the other Mac can't send its sound, as on an older Echo"
    )
  }

  static func soundDenied(_ name: String) -> String {
    String(
      localized: "\(name) doesn't allow sound now. Try again",
      comment:
        "Viewer: the speaker when the other Mac won't send its sound: the person there said no, or it is locked"
    )
  }

  static func soundAsking(_ name: String) -> String {
    String(
      localized: "Waiting for \(name) to allow sound",
      comment:
        "Viewer: the speaker, and a note, while the person at the other Mac is asked about sound"
    )
  }

  static func soundRefused(_ name: String) -> String {
    String(
      localized: "\(name) didn't allow sound",
      comment: "Viewer: a note once the person at the other Mac said no to sound"
    )
  }

  static func soundLost(_ name: String) -> String {
    String(
      localized: "\(name)'s sound stopped. Reconnect to try again",
      comment: "Viewer: the speaker when the connection's way for sound ended"
    )
  }

  static let soundOff = String(
    localized: "Sound off",
    comment: "Viewer: what VoiceOver says the speaker stands at while muted"
  )

  static let soundStarting = String(
    localized: "Sound starting",
    comment: "Viewer: what VoiceOver says the speaker stands at while the other Mac's sound is asked for"
  )

  static let soundPlaying = String(
    localized: "Sound playing",
    comment: "Viewer: what VoiceOver says the speaker stands at while the other Mac's sound plays"
  )

  static let soundWaiting = String(
    localized: "Sound waiting",
    comment: "Viewer: what VoiceOver says the speaker stands at while the person at the other Mac is asked about sound"
  )

  static let soundNotAllowed = String(
    localized: "Sound not allowed",
    comment: "Viewer: what VoiceOver says the speaker stands at while the other Mac won't send its sound"
  )

  static let soundNotAvailable = String(
    localized: "Sound not available",
    comment: "Viewer: what VoiceOver says the speaker stands at when the other Mac's sound can't come"
  )

  static let sound = String(localized: "Sound", comment: "Stats: the data the other Mac's sound takes as it plays")

  static func soundPerHour(_ size: String) -> String {
    String(
      localized: "About \(size) an hour",
      comment: "Stats: the data the other Mac's sound takes in an hour while something plays, as 36 MB"
    )
  }

  #if DEBUG
    static let soundQueue = String(
      localized: "Sound queue",
      comment: "Stats, debug builds: what waits to play of the other Mac's sound"
    )

    static func soundCounts(_ counts: SoundCounts) -> String {
      let (waiting, target, dry) = (counts.waiting, counts.target, counts.underruns)
      let (cut, dropped, filled) = (counts.trimmed, counts.dropped, counts.concealed)
      return String(
        localized: "\(waiting)/\(target) ms · \(dry) dry · \(cut) ms cut · \(dropped) dropped · \(filled) ms filled",
        comment:
          "Stats, debug builds: sound waiting of its aim, times it ran dry, sound cut, packets dropped, gaps filled"
      )
    }
  #endif
}
