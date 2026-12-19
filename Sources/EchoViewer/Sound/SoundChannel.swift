/// Where the link's datagram channel stands for a session's sound: opened the first time an ask needs it, and gone for
/// good once it ends or never opened.
enum SoundChannel: Equatable {
  /// Not opened yet.
  case closed
  /// Being opened.
  case opening
  /// Open: asks may go.
  case open
  /// Ended, or never opened: no ask on the link can be heard.
  case gone
}
