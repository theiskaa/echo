import EchoLink
import EchoTestSupport
import EchoWire

@testable import EchoFront

extension VisitOpened {
  /// A Mac as a visit is opened to it.
  ///
  /// - Parameters:
  ///   - address: Its address.
  ///   - key: The key it was paired with, if it was.
  ///   - invite: The code scanned off its screen, if the visit begins with one.
  ///   - codeAge: How long ago the code was read, whenever asked.
  /// - Returns: The Mac.
  static func sample(
    _ address: String = "work.local",
    key: KeyHash? = .sample("work"),
    invite: Invite? = nil,
    codeAge: Duration = .zero
  ) -> VisitOpened {
    VisitOpened(
      address: address,
      name: "work",
      key: key,
      typed: false,
      scanned: invite != nil,
      invite: invite,
      codeAge: { codeAge }
    )
  }
}
