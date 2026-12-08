import EchoFront
import EchoUI

@testable import EchoFront

extension VisitMacs {
  /// Two Macs with nothing chosen for either: each named and drawn as its own name says.
  static func plain(_ name: String, thisMac: String) -> VisitMacs {
    VisitMacs(
      name: name,
      ownName: name,
      icon: .guess(name),
      thisMac: thisMac,
      thisMacIcon: .guess(thisMac),
      here: .mac
    )
  }
}
