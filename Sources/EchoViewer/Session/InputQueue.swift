import EchoWire

/// What waits to go to the shared Mac, and the reader waiting for it, as one value: ``InputOutbox`` takes its steps
/// under its lock and wakes the reader each one hands back. A pointer move still waiting is replaced by a newer one,
/// unless it is the first move after a button went down, where a drag starts, which is kept as it went. A held key's
/// repeat still waiting is dropped as a newer repeat of its key, the key's up or a let go is queued, so a stalled link
/// never replays a burst of them and none lands after the let go; the up always goes. Every other key, and clicks,
/// scrolls and acknowledgements, are never merged or skipped, and keep their order with the moves around them.
struct InputQueue<Reader> {
  // A message waiting, whether it is a held key's repeat, and whether it is kept from being replaced.
  private struct Waiting {
    let message: InputMessage
    let isRepeat: Bool
    var kept = false
  }

  /// What a read finds.
  enum Read: Equatable {
    /// The next message.
    case message(InputMessage)
    /// Nothing more ever comes.
    case closed
    /// Nothing waits: the reader is kept, and handed the next message.
    case wait
  }

  private var waiting: [Waiting] = []
  private var reader: Reader?
  private var closed = false
  // Whether a button went down since the last move was put, so the next move with a button held starts a drag.
  private var pressed = false

  /// Whether a reader waits for the next message.
  var reads: Bool {
    reader != nil
  }

  /// Queues a message.
  ///
  /// - Parameters:
  ///   - message: The message.
  ///   - isRepeat: Whether it is a held key's repeat, which a newer repeat or the key's up replaces while it waits.
  /// - Returns: The reader to hand it to, when one waits; else it waits for one.
  mutating func put(_ message: InputMessage, isRepeat: Bool = false) -> Reader? {
    guard !closed else {
      return nil
    }
    let startsDrag = startsDrag(message)
    if let reader = take() {
      return reader
    }
    switch message {
    case .key(let key) where isRepeat || !key.down:
      waiting.removeAll { waiting in
        guard waiting.isRepeat, case .key(let other) = waiting.message else {
          return false
        }
        return other.code == key.code
      }
    case .letGo:
      waiting.removeAll(where: \.isRepeat)
    default:
      break
    }
    if case .pointer = message, !startsDrag, let last = Self.lastPointer(in: waiting) {
      waiting[last] = Waiting(message: message, isRepeat: false)
    } else {
      waiting.append(Waiting(message: message, isRepeat: isRepeat, kept: startsDrag))
    }
    return nil
  }

  /// A newer move takes the place of the move still waiting last, if one can be replaced.
  ///
  /// - Parameter message: The newer move.
  /// - Returns: Whether it took a waiting move's place; never for the first move of a drag, which goes in its turn.
  mutating func replacesMove(with message: InputMessage) -> Bool {
    guard !closed, case .pointer(let move) = message, !(pressed && !move.buttons.isEmpty),
      let last = Self.lastPointer(in: waiting)
    else {
      return false
    }
    pressed = false
    waiting[last] = Waiting(message: message, isRepeat: false)
    return true
  }

  /// Drops whatever waits and queues `message` alone, so it goes before anything put after it.
  ///
  /// - Returns: The reader to hand it to, when one waits; else it waits for one.
  mutating func replaceWaiting(with message: InputMessage) -> Reader? {
    guard !closed else {
      return nil
    }
    waiting = []
    pressed = false
    guard let reader = take() else {
      waiting = [Waiting(message: message, isRepeat: false)]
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
      return .message(waiting.removeFirst().message)
    }
    if closed || cancelled {
      return .closed
    }
    self.reader = reader
    return .wait
  }

  /// Ends the queue: nothing is taken from now, and nothing that waited is kept, so a password waiting behind a send
  /// that failed never outlives its session.
  ///
  /// - Returns: The reader that waited, to be told nothing more comes.
  mutating func close() -> Reader? {
    closed = true
    waiting = []
    return take()
  }

  private mutating func take() -> Reader? {
    defer { reader = nil }
    return reader
  }

  // Whether a message put now is the first move with a button held since one went down, which starts a drag; a button
  // going down makes the next one so, and any move ends that.
  private mutating func startsDrag(_ message: InputMessage) -> Bool {
    switch message {
    case .click(let click) where click.down:
      pressed = true
      return false
    case .pointer(let move):
      defer { pressed = false }
      return pressed && !move.buttons.isEmpty
    default:
      return false
    }
  }

  // The waiting pointer move a newer one replaces: the last message but acknowledgements, if it is a move and not the
  // first of a drag. Anything else after it, a key or a click, keeps it, as it happened first.
  private static func lastPointer(in waiting: [Waiting]) -> Int? {
    guard let last = waiting.lastIndex(where: { if case .frameAck = $0.message { false } else { true } }),
      case .pointer = waiting[last].message, !waiting[last].kept
    else {
      return nil
    }
    return last
  }
}
