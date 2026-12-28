import EchoLink
import EchoWire

/// What sharing this Mac looks like right now.
public struct HostState: Equatable, Sendable {
  /// A Mac asking to connect for the first time, waiting for the person to decide: with a code to compare, or with
  /// none once it scanned the code this Mac shows.
  public var request: PairingRequest?
  /// The name of the device connected now.
  public var viewer: String?
  /// What kind of device the one connected now said it is.
  public var viewerDevice: ViewerKind?
  /// The key of the Mac connected now, which the names chosen for it here are kept by.
  public var viewerKey: KeyHash?
  /// Whether the Mac connected now may control this one, or only watch.
  public var viewerMayControl = false
  /// The session whose Mac asks to hear this one, waiting for the person here to answer; nil while none does. A
  /// question is answered only for the session that asked it.
  public var askingToHear: Int?
  /// Whether the Mac connected now hears this one.
  public var viewerHears = false
  /// Whether Screen Recording is off for Echo here, so the Mac connected sees no picture. It holds for the session:
  /// Echo sees Screen Recording turned on only once it reopens, which ends it.
  public var pictureBlocked = false
  /// Whether the Mac connected may control this one, but Accessibility is off for Echo here, so it only watches.
  public var controlBlocked = false
  /// How this Mac's screen stands while a Mac is connected; unlocked while none is.
  public var lock = ScreenLock.unlocked
  /// How many sessions the person here stopped, with Echo's Stop or macOS's own, since the service was made: each holds
  /// its device off for ``HostService/stopHolds``.
  public var stops = 0
  /// A problem the person should hear about, such as an allowed Mac that couldn't be saved.
  public var problem: LinkError?
  /// Whether this Mac keeps too much of what connections left to take new ones (``LinkError/overfull``): no Mac more
  /// is let in, and sharing stops once the session running is over.
  public var isFull = false
  /// What last went between this Mac and the Mac connected, until the session ends.
  public var transferred: Transferred?
  /// Whether sharing listens on Echo's port, which it does once its listener has opened.
  public var isListening = false

  /// Nothing shared yet.
  public init() {}
}
