import SwiftUI

/// The arrow the keys row sends now and how many it has sent, each repeat counted, which change as fast as a held key
/// repeats: kept apart from the row's state, for the row alone to read from the environment, so the window isn't made
/// again with each repeat.
@MainActor
@Observable
public final class KeyRowBeat {
  /// The arrow going, from the pad or its own key; nil while none is.
  public var lit: KeyRowKey?
  /// How many arrows have gone, each repeat counted, so each lights and ticks as it goes.
  public var count: Int

  /// Creates the beat.
  ///
  /// - Parameters:
  ///   - lit: The arrow going.
  ///   - count: How many have gone.
  public init(lit: KeyRowKey? = nil, count: Int = 0) {
    self.lit = lit
    self.count = count
  }
}
