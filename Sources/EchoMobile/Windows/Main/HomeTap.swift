import EchoFront
import EchoLink
import EchoUI

/// What a tap on a Mac's row does on the home while the window is one column wide, by its kind, which the row's end
/// and what VoiceOver says of the tap both come from. A Mac that can be opened opens, or, beside a visit to another,
/// switches to it; one answering with another key opens too, as the visit explains. One that didn't answer, is
/// offline or isn't sharing leads to its page, which says what to do. One never paired leads to its page, where this
/// device's name stands above Open, until this device has paired with a Mac, and pairs after. One being opened shows
/// the visit, and one whose visit ended shows how.
enum HomeTap: Equatable {
  /// Opens the Mac.
  case open
  /// Leaves the Mac open here and opens this one.
  case switchTo
  /// Opens a Mac never paired, which asks it to allow this device.
  case pair
  /// Opens a Mac that answered with another key; the visit explains.
  case check
  /// Shows the Mac's page.
  case page
  /// Shows how the visit to the Mac ended.
  case ended
  /// Shows the visit being opened, where it stands.
  case busy

  /// What a tap on a Mac's row does.
  ///
  /// - Parameters:
  ///   - mac: The Mac, as found.
  ///   - opening: Whether it is being opened.
  ///   - ended: Whether a visit to it ended and still shows how.
  ///   - visiting: Whether another Mac is open here.
  ///   - hasPaired: Whether this device has paired with a Mac.
  /// - Returns: The tap.
  static func of(_ mac: ListedMac, opening: Bool, ended: Bool, visiting: Bool, hasPaired: Bool) -> HomeTap {
    if opening {
      return .busy
    }
    if ended {
      return .ended
    }
    if mac.otherKey {
      return .check
    }
    if mac.online == false || mac.sharing == false {
      return .page
    }
    if mac.pairedKey == nil {
      return hasPaired ? .pair : .page
    }
    return visiting ? .switchTo : .open
  }

  /// What the row's end shows for it: a pill with its word, a chevron, or a spinner.
  var action: HomeRowAction {
    switch self {
    case .open: .open(MacWords.open)
    case .switchTo: .open(MacWords.switchTo)
    case .pair: .open(MobileWords.pair)
    case .check: .open(MacWords.check)
    case .page, .ended: .page
    case .busy: .busy
    }
  }
}
