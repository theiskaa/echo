import EchoModel
import EchoViewer

extension ViewerPresenter {
  /// The speaker, over the picture on a Mac and in the bar on iOS, as the session's sound stands.
  ///
  /// - Parameters:
  ///   - standing: Where the session's sound stands.
  ///   - name: The other Mac's name.
  /// - Returns: The speaker.
  static func sound(_ standing: SoundStanding, name: String) -> SoundButtonState {
    switch standing {
    case .off:
      SoundButtonState(look: .muted, label: ViewerWords.hearSound(name), value: ViewerWords.soundOff)
    case .starting:
      SoundButtonState(look: .starting, label: ViewerWords.muteSound(name), value: ViewerWords.soundStarting)
    case .asking:
      SoundButtonState(look: .starting, label: ViewerWords.soundAsking(name), value: ViewerWords.soundWaiting)
    case .on:
      SoundButtonState(look: .playing, label: ViewerWords.muteSound(name), value: ViewerWords.soundPlaying)
    case .unavailable:
      SoundButtonState(
        look: .unavailable,
        label: ViewerWords.soundUnavailable(name),
        value: ViewerWords.soundNotAvailable
      )
    case .denied:
      SoundButtonState(look: .refused, label: ViewerWords.soundDenied(name), value: ViewerWords.soundNotAllowed)
    case .lost:
      SoundButtonState(look: .unavailable, label: ViewerWords.soundLost(name), value: ViewerWords.soundNotAvailable)
    }
  }
}
