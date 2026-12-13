import Synchronization

/// Frames on their way from the task that makes them to the one that passes them on, in order, read as a stream: on
/// the shared Mac from the encoder to the link, on the viewer from the link to the decoder. It says how many wait, so
/// the log can tell how deep it ran, and it calls `taken` each time one that waited is taken, so the side that adds
/// can make the next frame once the last has left. A class: both sides share it.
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
  }

  private struct State {
    var waiting: [Element] = []
    var reader: CheckedContinuation<Element?, Never>?
    var finished = false
  }

  private let state = Mutex(State())
  private let taken: @Sendable () -> Void

  /// An empty queue.
  ///
  /// - Parameter taken: Called, on no particular thread, each time a frame that waited is taken.
  public init(taken: @escaping @Sendable () -> Void = {}) {
    self.taken = taken
  }

  /// How many frames wait, not counting one already taken.
  public var count: Int {
    state.withLock { $0.waiting.count }
  }

  /// Reads the frames from here.
  ///
  /// - Returns: The reader.
  public func makeAsyncIterator() -> Iterator {
    Iterator(queue: self)
  }

  /// Adds a frame after those waiting; once the queue is finished it goes nowhere.
  ///
  /// - Parameter element: The frame.
  public func put(_ element: Element) {
    let reader = state.withLock { state -> CheckedContinuation<Element?, Never>? in
      guard !state.finished else {
        return nil
      }
      guard let reader = state.reader else {
        state.waiting.append(element)
        return nil
      }
      state.reader = nil
      return reader
    }
    reader?.resume(returning: element)
  }

  /// No more frames come: those waiting are still read, then the reader hears the end.
  public func finish() {
    let reader = state.withLock { state in
      state.finished = true
      defer { state.reader = nil }
      return state.reader
    }
    reader?.resume(returning: nil)
  }

  // The next frame, waiting for one; nil once finished and empty, or when the reading task is cancelled. One reader at
  // a time.
  private func take() async -> Element? {
    await withTaskCancellationHandler {
      await withCheckedContinuation { (continuation: CheckedContinuation<Element?, Never>) in
        let (ready, waited) = state.withLock { state -> (Element??, Bool) in
          if !state.waiting.isEmpty {
            return (.some(state.waiting.removeFirst()), true)
          }
          if state.finished || Task.isCancelled {
            return (.some(nil), false)
          }
          state.reader = continuation
          return (nil, false)
        }
        if let ready {
          continuation.resume(returning: ready)
        }
        if waited {
          taken()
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
