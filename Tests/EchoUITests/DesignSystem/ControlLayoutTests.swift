import SwiftUI
import Testing

@testable import EchoUI

struct ControlLayoutTests {
  @Test("where text grows a wide control may go under its row's name at every size, another only at accessibility ones")
  func controlMayGoUnder() {
    let grows = ControlLayout.growsWithText
    let ordinary: [DynamicTypeSize] = [.large, .xLarge, .xxxLarge]
    #expect(ordinary.map { ControlLayout.controlMayGoUnder(at: $0, wide: true) } == ordinary.map { _ in grows })
    #expect(ordinary.map { ControlLayout.controlMayGoUnder(at: $0) } == ordinary.map { _ in false })
    #expect(ControlLayout.controlMayGoUnder(at: .accessibility1) == grows)
  }
}
