import EchoWire

extension FileReceiving {
  /// How a received transfer ends, and what each end leaves: what the sender is told, whether this end finishes its
  /// direction, whether the file open is closed, and whether what was written stays.
  enum Ending: Sendable, Equatable {
    /// Done came and everything is in place: these are the names at the top.
    case landed([String])
    /// The stream ended before done: what was written stays, to be taken up, and the file open is closed.
    case cut
    /// This end failed it: the sender is told, the file open closed, and nothing kept.
    case failed(FileFailure)
    /// The person cancelled: the sender is told, this end's direction finishes, the file open is closed, and nothing
    /// is kept.
    case cancelled
    /// The sender failed it: nothing is said back, the file open is left to go with the store, and nothing is kept.
    case failedThere(FileFailure)
    /// The sender won't go on with a transfer taken up: nothing is said back, and nothing is kept.
    case refused(FileRefusal)

    /// What the sender is told, if anything.
    var told: FileMessage? {
      switch self {
      case .failed(let failure): .failed(failure)
      case .cancelled: .failed(.cancelled)
      case .landed, .cut, .failedThere, .refused: nil
      }
    }

    /// Whether this end finishes its direction once it has told the sender.
    var finishes: Bool {
      self == .cancelled
    }

    /// Whether the file open is closed.
    var closesFile: Bool {
      switch self {
      case .cut, .failed, .cancelled: true
      case .landed, .failedThere, .refused: false
      }
    }

    /// Whether what was written stays, landed or to be taken up; else the store is thrown away.
    var keeps: Bool {
      switch self {
      case .landed, .cut: true
      case .failed, .cancelled, .failedThere, .refused: false
      }
    }

    /// How the transfer arrived, as the caller is told.
    ///
    /// - Parameter kept: What was taken, which a cut transfer is taken up with.
    /// - Returns: The arrival.
    func arrival(_ kept: PartialArrival) -> FileArrival {
      switch self {
      case .landed(let roots): .arrived(roots)
      case .cut: .cut(kept)
      case .failed(let failure), .failedThere(let failure): .failed(failure)
      case .cancelled: .failed(.cancelled)
      case .refused(let refusal): .refused(refusal)
      }
    }
  }
}
