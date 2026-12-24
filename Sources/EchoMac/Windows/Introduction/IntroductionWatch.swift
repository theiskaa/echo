import EchoFront
import EchoLink
import EchoUI

/// What the main window keeps to follow the introduction: what it last saw of it, and the wait before the next look.
struct IntroductionWatch {
  /// Where the person is, and what ends a page or the introduction.
  struct Place: Equatable {
    /// The page; nil while none shows.
    var step: IntroductionStep?
    /// Whether they are in Echo itself.
    var isOver: Bool
    /// Whether nothing is left to set up (``IntroductionProgress/finish()``).
    var isSetUp: Bool
    /// Whether a visit is open.
    var isVisiting: Bool
    /// Every Mac and device paired.
    var paired: Set<KeyHash>
    /// The permissions that are on.
    var allowed: Set<Permission>
    /// Where the permission guide is, whichever window opened it; nil while it is closed.
    var guide: GuideMark?
    /// Whether sharing the person chose waits (``EchoController/sharingWaits``).
    var sharingWaits: Bool
  }

  /// Where the person was as last seen; nil before the first look at it.
  var place: Place?
  /// What the looks went by as last seen.
  var look: IntroductionLook?
  /// The wait before the next look, and the task that waits; nil while none is due.
  var wait: Duration?
  var waiting: Task<Void, Never>?
  /// What follows it, for the window's life.
  var followings: [Following] = []
}
