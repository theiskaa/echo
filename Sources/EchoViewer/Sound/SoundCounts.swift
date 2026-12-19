/// What the sound playing here has done so far, for the stats and the log: how much waits to play, what it aims to
/// keep, and what it did to keep going. Counts only, never sound.
public struct SoundCounts: Sendable, Equatable {
  /// Milliseconds of sound waiting to play now.
  public var waiting = 0
  /// Milliseconds it aims to keep waiting.
  public var target = 0
  /// Packets that arrived.
  public var arrived = 0
  /// Times it ran dry and waited to start again.
  public var underruns = 0
  /// Milliseconds of the oldest sound dropped, as too much waited.
  public var trimmed = 0
  /// Packets dropped: later than their turn, a second copy, or of another setup.
  public var dropped = 0
  /// Milliseconds of silence played in a missing or undecodable packet's place.
  public var concealed = 0

  /// Counts all at zero.
  public init() {}

  /// The counts as the log shows them.
  var logLine: String {
    "\(waiting) ms waiting of \(target) ms, \(arrived) arrived, \(dropped) dropped; \(underruns) underruns, "
      + "\(concealed) ms concealed, \(trimmed) ms trimmed"
  }
}
