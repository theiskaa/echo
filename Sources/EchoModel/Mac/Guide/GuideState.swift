/// The permission guide: the card beside System Settings that shows how to allow Echo, step by step.
public struct GuideState: Equatable, Sendable {
  /// The status line at the card's foot.
  public enum Status: Equatable, Sendable {
    /// "Waiting for you…", while the person acts in System Settings.
    case waiting(String)
    /// "Accessibility is on." or "All set.", with a tick.
    case on(String)
    /// "Reopening…", while Echo opens again.
    case reopening(String)
  }

  /// Where the permission sits among those this place needs: "1 of 2"; nil for one alone.
  public var label: String?
  /// "Turn on Accessibility", or what stands in the way: an old entry, or Echo outside Applications.
  public var title: String
  /// What the permission is for, or more on what stands in the way.
  public var line: String
  /// The checklist; none while Echo must be moved first.
  public var steps: [GuideStep]
  /// "Echo is already in the list?", which shows the steps for an old entry; nil while they show, and once Echo is
  /// listed as it should be.
  public var listed: String?
  /// Where it stands.
  public var status: Status
  /// "Reopen", for when the person chose Later in macOS's sheet; nil hides it.
  public var reopen: String?
  /// "Close".
  public var close: String
  /// "Show in Finder", while Echo isn't in Applications and must be moved there first; nil when it is.
  public var showInFinder: String?
  /// Whether the ghost may show the way into the list.
  public var showsGhost: Bool

  /// Creates the guide.
  public init(
    label: String?,
    title: String,
    line: String,
    steps: [GuideStep],
    listed: String? = nil,
    status: Status,
    reopen: String? = nil,
    close: String,
    showInFinder: String? = nil,
    showsGhost: Bool
  ) {
    self.label = label
    self.title = title
    self.line = line
    self.steps = steps
    self.listed = listed
    self.status = status
    self.reopen = reopen
    self.close = close
    self.showInFinder = showInFinder
    self.showsGhost = showsGhost
  }

  /// Whether the guide waits for the person, so what they say of the list counts.
  public var isWaiting: Bool {
    if case .waiting = status {
      true
    } else {
      false
    }
  }
}
