import EchoTestSupport
import Testing

@testable import EchoLink

struct PairingRequestTests {
  @Test("a request with a code is told apart by its digits, and each scan's by a number of its own that is no code")
  func ids() {
    let compared = PairingRequest(name: "Home", code: SampleCode.code)
    let scanned = PairingRequest(scanned: "iPhone")
    #expect(compared.id == SampleCode.code.digits)
    #expect(scanned.code == nil)
    #expect(scanned.id != PairingRequest(scanned: "iPhone").id)
    #expect(scanned.id.count != SampleCode.code.digits.count)
  }
}
