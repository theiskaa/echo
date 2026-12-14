import EchoUI
import EchoViewer

extension ViewerPresenter {
  /// The speaker at the picture's top right, as the session's sound stands.
  ///
  /// - Parameters:
  ///   - standing: Where the session's sound stands.
  ///   - name: The other Mac's name.
  /// - Returns: The speaker.
  static func sound(_ standing: SoundStanding, name: String) -> SoundButtonState {
    switch standing {
    case .off:
      SoundButtonState(look: .muted, label: ViewerWords.hearSound(name))
    case .starting:
      SoundButtonState(look: .starting, label: ViewerWords.muteSound(name))
    case .on:
      SoundButtonState(look: .playing, label: ViewerWords.muteSound(name))
    case .unavailable:
      SoundButtonState(look: .unavailable, label: ViewerWords.soundUnavailable(name))
    case .denied:
      SoundButtonState(look: .unavailable, label: ViewerWords.soundDenied(name))
    }
  }
}
