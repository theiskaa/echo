import Foundation

/// Where the permission guide was, kept across launches: Screen Recording's guide ends with macOS's Quit & Reopen,
/// and the copy that opens picks the guide up from here.
struct GuideMark: Codable, Equatable {
  /// Where the guide was opened from, which comes back in front when it is done.
  enum Origin: String, Codable {
    case setup
    case introduction
    case settings
    case main

    /// Where the banner's Allow… comes back to, as it has no list of its own: what Settings shows, or the
    /// introduction while a page of it does.
    ///
    /// - Parameter introducing: Whether one does.
    /// - Returns: The place.
    static func banner(introducing: Bool) -> Origin {
      introducing ? .introduction : .settings
    }

    /// Whether this Mac counts as shared here. The introduction goes by what the person chose, as its page does:
    /// sharing goes off by itself while it can't start, and the guide would then leave Screen Recording out.
    ///
    /// - Parameters:
    ///   - chosen: Whether the person chose to share it.
    ///   - running: Whether sharing runs.
    /// - Returns: Whether it does.
    func counts(chosen: Bool, running: Bool) -> Bool {
      self == .introduction ? chosen : running
    }

    /// The permissions this place needs, which the guide counts and goes through: both, but in Setup and the
    /// introduction, which show Screen Recording only while this Mac is shared.
    ///
    /// - Parameter sharing: Whether this Mac is shared.
    /// - Returns: The permissions.
    func needs(sharing: Bool) -> Set<Permission> {
      switch self {
      case .setup, .introduction: Set(Permission.needed(sharing: sharing))
      case .settings, .main: Set(Permission.allCases)
      }
    }
  }

  /// How long a mark is picked up after it was written: 10 minutes covers a password and a slow quit, and a launch
  /// later than that never brings back a guide the person left.
  static let resumeWindow = Duration.seconds(600)

  /// The permission guided.
  var permission: Permission
  /// Where the guide was opened from.
  var origin: Origin
  /// Whether a drag of Echo landed in System Settings.
  var dropped: Bool
  /// Whether Echo's entry in the list was an old one, still to be removed.
  var stale = false
  /// When it was written.
  var at: Date

  /// Whether a launch at `now` picks the guide up: within ``resumeWindow`` of the mark, and never from a mark the
  /// clock has since gone back past.
  ///
  /// - Parameter now: The launch.
  /// - Returns: Whether to pick it up.
  func resumes(now: Date) -> Bool {
    let age = now.timeIntervalSince(at)
    return age >= 0 && Duration.seconds(age) < Self.resumeWindow
  }
}
