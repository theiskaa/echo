#if DEBUG
  import Synchronization

  /// How many times a directory listed its Macs (``MacDirectory/listed``) in a task that counts them, the paired Macs
  /// matched to where they answer each time: for a test that a draw lists them once.
  public final class MacListings: Sendable {
    /// The count of the task under way, while one counts.
    @TaskLocal public static var counting: MacListings?

    private let count = Mutex(0)

    /// Creates a count of none.
    public init() {}

    /// The listings so far.
    public var listed: Int {
      count.withLock { $0 }
    }

    /// One more listing.
    func add() {
      count.withLock { $0 += 1 }
    }
  }
#endif
