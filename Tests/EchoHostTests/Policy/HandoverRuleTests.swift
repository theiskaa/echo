import EchoLink
import EchoTestSupport
import Foundation
import Testing

@testable import EchoHost

struct HandoverRuleTests {
  private let viewer = KeyHash.sample("viewer")
  private let other = KeyHash.sample("other")

  @Test("the same viewer back with the pointer as it was keeps the picture; anyone else stops it")
  func closing() {
    #expect(HandoverRule.closing((viewer, false), for: viewer, showingPointer: false) == .handOver)
    #expect(HandoverRule.closing((viewer, false), for: viewer, showingPointer: true) == .goodbye)
    #expect(HandoverRule.closing((viewer, false), for: other, showingPointer: false) == .goodbye)
  }
}
