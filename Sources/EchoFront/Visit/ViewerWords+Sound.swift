import Foundation

/// The viewer's words for the speaker at the picture's top right. `name` is the other Mac's name.
extension ViewerWords {
  static func hearSound(_ name: String) -> String {
    String(
      localized: "Hear \(name)",
      comment: "Viewer: the speaker over the picture while muted, as VoiceOver and the pointer resting on it say"
    )
  }

  static func muteSound(_ name: String) -> String {
    String(
      localized: "Mute \(name)",
      comment: "Viewer: the speaker over the picture while the other Mac's sound plays, or is asked for"
    )
  }

  static func soundUnavailable(_ name: String) -> String {
    String(
      localized: "\(name)'s sound isn't available. Try again",
      comment: "Viewer: the speaker over the picture when the other Mac can't send its sound, as on an older Echo"
    )
  }

  static func soundDenied(_ name: String) -> String {
    String(
      localized: "\(name) isn't sharing its sound now. Try again",
      comment: "Viewer: the speaker over the picture when the other Mac won't send its sound, as while it is locked"
    )
  }
}
