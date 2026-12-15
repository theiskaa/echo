import EchoWire

/// Which message may come next to a receiver, by where its transfer stands: receiving, waiting to hear where a
/// transfer taken up goes on from, or inside a packed block until its last slice. A failure may always come. Whether
/// what may come is right, an entry's place or a file's size, is ``FileIntake``'s to say, and a block's bytes
/// ``FileUnpacking``'s.
struct FileOrder: Sendable, Equatable {
  /// Where a transfer stands.
  enum Stand: Sendable, Equatable {
    /// Entries, data, blocks and done may come.
    case receiving
    /// Taken up after this resume: only where it goes on from, or a refusal its way allows.
    case resuming(FileResume)
    /// A block's header came: only its slices, until it is whole.
    case inBlock
  }

  /// What a message that came is.
  enum Verdict: Sendable, Equatable {
    /// It may come: the receiver takes it.
    case takes
    /// The sender won't go on with a transfer taken up: it ends so.
    case refused(FileRefusal)
    /// It may not come now: the transfer fails as a bad entry.
    case outOfTurn
  }

  /// Where the transfer stands now.
  private(set) var stand: Stand

  /// A transfer from its start, or taken up after `resumed`.
  ///
  /// - Parameter resumed: The resume this Mac said where it stands in; nil for a transfer from its start.
  init(resumed: FileResume?) {
    stand = resumed.map(Stand.resuming) ?? .receiving
  }

  /// What `message` is, where the transfer stands now.
  ///
  /// - Parameter message: The message that came.
  /// - Returns: Its verdict.
  func verdict(on message: FileMessage) -> Verdict {
    switch (stand, message) {
    case (_, .failed):
      return .takes
    case (.resuming, .from):
      return .takes
    case (.resuming(let resumed), .refuse(let refusal)) where !resumed.sharedMacReceives && resumed.allows(refusal):
      return .refused(refusal)
    case (.inBlock, .packed):
      return .takes
    case (.receiving, .entry), (.receiving, .data), (.receiving, .block), (.receiving, .done):
      return .takes
    case (_, .offer), (_, .fetch), (_, .accept), (_, .refuse), (_, .entry), (_, .data), (_, .block), (_, .packed),
      (_, .done), (_, .landed), (_, .credit), (_, .resume), (_, .held), (_, .from):
      return .outOfTurn
    }
  }

  /// The receiver took `message`: where the transfer stands after it.
  ///
  /// - Parameter message: The message, one ``verdict(on:)`` said it takes.
  mutating func took(_ message: FileMessage) {
    switch message {
    case .from: stand = .receiving
    case .block: stand = .inBlock
    default: break
    }
  }

  /// The block arriving came whole: what it held was taken as if it had come in its place.
  mutating func blockWhole() {
    stand = .receiving
  }
}
