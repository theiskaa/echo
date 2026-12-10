import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoFront

@MainActor
struct PairingCodeGroupedTests {
  @Test("a code shows as two groups of three, leading zeros kept")
  func grouped() {
    // Made the real way from fixed keys and values: "007117".
    let code = PairingCode(
      host: KeyHash.sample("host key"),
      viewer: KeyHash.sample("viewer key"),
      hostValue: PairingBytes(InlineArray { UInt8($0) }),
      viewerValue: PairingBytes(InlineArray { UInt8(35 + $0) })
    )
    #expect(code.digits == "007117")
    #expect(code.grouped == "007 117")
  }
}
