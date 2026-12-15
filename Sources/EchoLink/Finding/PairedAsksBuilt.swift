#if DEBUG
  import Synchronization

  /// How many times a directory built its paired Macs' addresses to ask in a task that counts them: for a test that a
  /// look waiting for a place to ask from builds them no more than it must.
  public final class PairedAsksBuilt: Sendable {
    /// The count of the task under way, while one counts.
    @TaskLocal public static var counting: PairedAsksBuilt?

    private let count = Mutex(0)

    /// Creates a count of none.
    public init() {}

    /// The times built so far.
    public var built: Int {
      count.withLock { $0 }
    }

    /// One more time built.
    func add() {
      count.withLock { $0 += 1 }
    }
  }
#endif
