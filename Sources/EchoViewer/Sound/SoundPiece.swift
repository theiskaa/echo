import Foundation

/// One packet's place in what plays, in order.
enum SoundPiece: Sendable, Equatable {
  /// An Opus packet to decode and play.
  case sound(Data)
  /// A packet that never came: its time is filled, never waited for.
  case missing
  /// The run ended in silence: what is queued plays out, then nothing until a new run.
  case quiet
}
