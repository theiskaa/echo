import EchoWire

/// What waits to go to the shared Mac, and the reader waiting for it, as one value: ``InputOutbox`` takes its steps
/// under its lock and wakes the reader each one hands back. A pointer move still waiting is replaced by a newer one;
/// keys, clicks, scrolls and acknowledgements are never merged or skipped.
struct InputQueue<Reader> {
  /// What a read finds.
  enum Read: Equatable {
    /// The next message.
    case message(InputMessage)
    /// Nothing more ever comes.
    case closed
    /// Nothing waits: the reader is kept, and handed the next message.
    case wait
  }

  private var waiting: [InputMessage] = []
  private var reader: Reader?
  private var closed = false

  /// Queues a message.
  ///
  /// - Returns: The reader to hand it to, when one waits; else it waits for one.
  mutating func put(_ message: InputMessage) -> Reader? {
    guard !closed else {
      return nil
    }
    if let reader = take() {
      return reader
    }
    if case .pointer = message, let waiting = Self.lastPointer(in: waiting) {
      self.waiting[waiting] = message
    } else {
      waiting.append(message)
    }
    return nil
  }

  /// Drops whatever waits and queues `message` alone, so it goes before anything put after it.
  ///
  /// - Returns: The reader to hand it to, when one waits; else it waits for one.
  mutating func replaceWaiting(with message: InputMessage) -> Reader? {
    guard !closed else {
      return nil
    }
    waiting = []
    guard let reader = take() else {
      waiting = [message]
      return nil
    }
    return reader
  }

  /// A reader asks for the next message.
  ///
  /// - Parameters:
  ///   - reader: Who asks, kept when nothing waits.
  ///   - cancelled: Whether its task was cancelled, which ends it as a close does.
  /// - Returns: What it finds.
  mutating func read(as reader: Reader, cancelled: Bool) -> Read {
    if !waiting.isEmpty {
      return .message(waiting.removeFirst())
    }
    if closed || cancelled {
      return .closed
    }
    self.reader = reader
    return .wait
  }

  /// Ends the queue: nothing is taken from now.
  ///
  /// - Returns: The reader that waited, to be told nothing more comes.
  mutating func close() -> Reader? {
    closed = true
    return take()
  }

  private mutating func take() -> Reader? {
    defer { reader = nil }
    return reader
  }

  // The waiting pointer move a newer one replaces: the last message but acknowledgements, if it is a move. Anything
  // else after it, a key or a click, keeps it, as it happened first.
  private static func lastPointer(in waiting: [InputMessage]) -> Int? {
    guard let last = waiting.lastIndex(where: { if case .frameAck = $0 { false } else { true } }),
      case .pointer = waiting[last]
    else {
      return nil
    }
    return last
  }
}
