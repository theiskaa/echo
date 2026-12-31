import EchoFront

extension GlyphState {
  /// What VoiceOver says of the menu bar item, after its name.
  var spoken: String {
    switch self {
    case .idle:
      MacWords.sharingOff
    case .sharing:
      MainWords.thisMacShared
    case .visiting:
      MenuWords.visiting
    case .inUse:
      MenuWords.inUse
    case .hearing(let name):
      MenuWords.hearing(name)
    case .connecting:
      MacWords.connecting
    case .notShared:
      MenuWords.sharingCouldntStart
    }
  }
}
