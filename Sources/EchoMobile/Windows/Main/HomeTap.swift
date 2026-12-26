import EchoFront
import EchoLink
import EchoUI

/// What a tap on a Mac on the home does, the same at any width, which the row's end and what VoiceOver says of the tap
/// both come from. A paired Mac opens watching, or is tried again where it didn't answer, is away, or answered with
/// another key, which the visit then explains; beside a visit to another Mac it switches to it. One there but not
/// sharing leads to its page, which says how to turn sharing on. One found nearby and never paired pairs once this
/// device has paired with a Mac, and before that leads to its page, where this device's name stands above Open. One
/// being opened shows the visit where it stands.
enum HomeTap: Equatable {
  /// Opens the Mac, or tries it again.
  case open
  /// Leaves the Mac open here and opens this one.
  case switchTo
  /// Opens a Mac never paired, which asks it to allow this device.
  case pair
  /// Shows the page of a Mac never paired, before this device's first pairing, where it is named first.
  case nameFirst
  /// Shows the Mac's page.
  case page
  /// Shows the visit being opened, where it stands.
  case busy

  /// What a tap on a Mac does.
  ///
  /// - Parameters:
  ///   - mac: The Mac, as found.
  ///   - opening: Whether it is being opened.
  ///   - visiting: Whether another Mac is open here.
  ///   - hasPaired: Whether this device has paired with a Mac.
  /// - Returns: The tap.
  static func of(_ mac: ListedMac, opening: Bool, visiting: Bool, hasPaired: Bool) -> HomeTap {
    if opening {
      return .busy
    }
    if mac.pairedKey == nil {
      return hasPaired ? .pair : .nameFirst
    }
    if !mac.otherKey, mac.online == true, mac.sharing == false {
      return .page
    }
    return visiting ? .switchTo : .open
  }

  /// What the tap sends, and what the row's end shows for it.
  var action: HomeRowAction {
    switch self {
    case .open: .open
    case .switchTo: .switchTo(MacWords.switchTo)
    case .pair: .pair(MobileWords.pair, opens: true)
    case .nameFirst: .pair(MobileWords.pair, opens: false)
    case .page: .page
    case .busy: .busy
    }
  }
}
