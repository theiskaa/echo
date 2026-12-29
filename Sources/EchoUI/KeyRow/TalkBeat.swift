import SwiftUI

/// How loud the person is as they talk to type, as fast as the microphone tells it: kept apart from the talk's state,
/// for its meter alone to read from the environment (``TalkMeter``), so the window isn't made again with each sound.
/// Nothing moves while it doesn't change.
@MainActor
@Observable
public final class TalkBeat {
  /// How tall each sound's bar stands, from 0 to 1, the newest last, as many as the widest meter shows.
  private(set) var bars: [Double] = []
  /// How many sounds were heard, which the meter travels by.
  private(set) var count = 0

  /// Creates the beat, with nothing heard.
  public init() {}

  /// The microphone heard the next tenth of a second.
  ///
  /// - Parameter levels: Its peaks, from 0 to 1 in even steps of the sound's own height, the oldest first.
  public func hear(_ levels: [Float]) {
    bars = (bars + levels.map(TalkLayout.bar))
      .suffix(TalkLayout.mostBars)
    count += levels.count
  }

  /// Forgets what was heard, as a talk ends.
  public func clear() {
    bars = []
  }
}
