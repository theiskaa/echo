/// Opens a connection's datagram channel once, for every send and receive after, and keeps what came of the open, the
/// channel or none. A caller cancelled while it waits stops waiting at once; the one open goes on for the others.
actor DatagramDoor<Channel: Sendable> {
  // Where the one open is: not started, under way, or done, with the channel it came to, if any.
  private enum State {
    case idle
    case opening(Task<Channel?, Never>)
    case finished(Channel?)
  }

  private let open: @Sendable () async -> Channel?
  private var state = State.idle
  /// How many callers wait for the open now, as tests count them.
  private(set) var waiting = 0

  /// A door that opens its channel with `open`.
  ///
  /// - Parameter open: Opens the channel: nil when it can't be.
  init(open: @escaping @Sendable () async -> Channel?) {
    self.open = open
  }

  /// The channel, opened the first time it is asked for.
  ///
  /// - Returns: The channel, or nil when it couldn't be opened or the caller was cancelled.
  func channel() async -> Channel? {
    let opening: Task<Channel?, Never>
    switch state {
    case .idle:
      opening = start()
    case .opening(let task):
      opening = task
    case .finished(let channel):
      return channel
    }
    waiting += 1
    defer { waiting -= 1 }
    let race = Race<Channel?>()
    return await withTaskCancellationHandler {
      await withCheckedContinuation { waiting in
        race.wait(waiting)
        // Unstructured: hands this caller the open's outcome, unless its cancellation came first.
        Task { race.settle(await opening.value) }
      }
    } onCancel: {
      race.settle(nil)
    }
  }

  private func start() -> Task<Channel?, Never> {
    let open = open
    // Unstructured: the one open of the link's channel, kept once done.
    let opening = Task { () -> Channel? in
      let channel = await open()
      self.finish(channel)
      return channel
    }
    state = .opening(opening)
    return opening
  }

  private func finish(_ channel: Channel?) {
    state = .finished(channel)
  }
}
