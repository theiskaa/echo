import Synchronization

/// Frames on their way from the task that makes them to the one that passes them on, in order, read as a stream: on
/// the shared Mac from the encoder to the link, on the viewer from the link to the decoder. A frame that decodes alone
/// takes the place of every frame still waiting before it, as nothing after it is made from them; any other waits its
/// turn, as the frames after it are made from it, so none that a later frame needs is ever left out. What waits is so
/// never older than the newest frame that decodes alone, and the side that adds keeps it short by making no frame
/// while one is ``outstanding``. It says how many wait and how many it left out, so the log can tell how deep it ran,
/// and it calls `passedOn` each time the reader is done with a frame, as it says with ``passedOn()`` or comes back for
/// the next, so the side that adds can make the next. A class: both sides share it.
public final class FrameQueue<Element: Sendable>: AsyncSequence, Sendable {
  /// Reading never fails: the end is nil.
  public typealias Failure = Never

  /// Reads the frames in order, ending once the queue is finished and empty, or when the reading task is cancelled.
  public struct Iterator: AsyncIteratorProtocol {
    let queue: FrameQueue

    /// The next frame, or nil at the end.
    public mutating func next() async -> Element? {
      await queue.take()
    }

    /// The reader is done with the frame it took, as ``FrameQueue/passedOn()`` says.
    public func passedOn() {
      queue.passedOn()
    }
  }

  private struct State {
    var waiting: [Element] = []
    var reader: CheckedContinuation<Element?, Never>?
    // A frame the reader took and hasn't come back from.
    var inHand = false
    var finished = false
    var dropped = 0
  }

  private let state = Mutex(State())
  private let startsAfresh: @Sendable (Element) -> Bool
  private let done: @Sendable () -> Void

  /// An empty queue.
  ///
  /// - Parameters:
  ///   - startsAfresh: Whether a frame decodes alone, and so takes the place of those waiting before it.
  ///   - passedOn: Called, on no particular thread, each time the reader is done with a frame.
  public init(
    startsAfresh: @escaping @Sendable (Element) -> Bool,
    passedOn: @escaping @Sendable () -> Void = {}
  ) {
    self.startsAfresh = startsAfresh
    done = passedOn
  }

  /// How many frames wait, not counting one the reader took.
  public var count: Int {
    state.withLock { $0.waiting.count }
  }

  /// How many frames wait or are still in the reader's hands: those not yet passed on.
  public var outstanding: Int {
    state.withLock { $0.waiting.count + ($0.inHand ? 1 : 0) }
  }

  /// How many frames a frame that decodes alone took the place of, so far.
  public var dropped: Int {
    state.withLock { $0.dropped }
  }

  /// Whether a reader waits for the next frame, which then goes to it rather than in line.
  var readerWaits: Bool {
    state.withLock { $0.reader != nil }
  }

  /// Reads the frames from here.
  ///
  /// - Returns: The reader.
  public func makeAsyncIterator() -> Iterator {
    Iterator(queue: self)
  }

  /// Adds a frame after those waiting, or in their place when it decodes alone; once the queue is finished it goes
  /// nowhere.
  ///
  /// - Parameter element: The frame.
  /// - Returns: The frames it took the place of, oldest first, which never go on.
  @discardableResult
  public func put(_ element: Element) -> [Element] {
    let afresh = startsAfresh(element)
    let (reader, left) = state.withLock { state -> (CheckedContinuation<Element?, Never>?, [Element]) in
      guard !state.finished else {
        return (nil, [])
      }
      guard let reader = state.reader else {
        let left = afresh ? state.waiting : []
        if afresh {
          state.waiting = []
          state.dropped += left.count
        }
        state.waiting.append(element)
        return (nil, left)
      }
      state.reader = nil
      state.inHand = true
      return (reader, [])
    }
    reader?.resume(returning: element)
    return left
  }

  /// The reader is done with the frame it took, as the link has taken it: it no longer counts as outstanding. Coming
  /// back for the next frame says the same.
  public func passedOn() {
    let held = state.withLock { state in
      defer { state.inHand = false }
      return state.inHand
    }
    if held {
      done()
    }
  }

  /// No more frames come: those waiting are still read, then the reader hears the end.
  public func finish() {
    let reader = state.withLock { state in
      state.finished = true
      state.inHand = false
      defer { state.reader = nil }
      return state.reader
    }
    reader?.resume(returning: nil)
  }

  // The next frame, waiting for one; nil once finished and empty, or once the reading task is cancelled, though frames
  // wait. One reader at a time; coming back passes the last frame on.
  private func take() async -> Element? {
    passedOn()
    return await withTaskCancellationHandler {
      await withCheckedContinuation { (continuation: CheckedContinuation<Element?, Never>) in
        let ready = state.withLock { state -> Element?? in
          // A reader that was cancelled leaves what waits: those frames are for a session that is over.
          if Task.isCancelled {
            return .some(nil)
          }
          if !state.waiting.isEmpty {
            state.inHand = true
            return .some(state.waiting.removeFirst())
          }
          if state.finished {
            return .some(nil)
          }
          state.reader = continuation
          return nil
        }
        if let ready {
          continuation.resume(returning: ready)
        }
      }
    } onCancel: {
      let reader = state.withLock { state in
        defer { state.reader = nil }
        return state.reader
      }
      reader?.resume(returning: nil)
    }
  }
}
