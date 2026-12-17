import EchoFront
import EchoHost
import EchoUI
import Foundation

/// The Mac using this one, as the banner and the menu bar panel both describe it: by the name the person chose for it,
/// since when, and what this Mac gives it.
struct SharingPerson: Equatable {
  /// What this Mac gives the Mac using it, what it can't give first.
  enum Condition: Equatable {
    /// Screen Recording is off here, so it sees nothing.
    case unseen
    /// Accessibility is off here, so a Mac allowed to control only watches.
    case watchingOnly
    /// It controls this Mac.
    case controlling
    /// It watches this Mac, as it is only allowed to.
    case watching
  }

  /// Its name: the one the person chose for its key, else its own.
  let name: String
  /// Its icon: the one the person chose for its key, else as the device it said it is.
  let icon: MacIcon
  /// When it came in, as a time of day.
  let since: String
  /// What this Mac gives it.
  let condition: Condition

  /// The Mac using this one, or nil while none is.
  ///
  /// - Parameters:
  ///   - host: The shared Mac's state.
  ///   - since: When the Mac came in.
  ///   - looks: The names and icons the person chose, which name the Mac by its key over its own.
  init?(_ host: HostState, since: Date, looks: MacLooks) {
    guard let own = host.viewer else {
      return nil
    }
    let look = host.viewerKey.map(looks.look(ofKey:)) ?? MacLook()
    name = look.shownName(own: own)
    icon = look.shownIcon(own: own, device: host.viewerDevice)
    self.since = since.formatted(date: .omitted, time: .shortened)
    condition =
      if host.pictureBlocked {
        .unseen
      } else if host.controlBlocked, host.viewerMayControl {
        .watchingOnly
      } else {
        host.viewerMayControl ? .controlling : .watching
      }
  }
}
