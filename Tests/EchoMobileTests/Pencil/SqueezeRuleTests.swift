import CoreGraphics
import Testing

@testable import EchoMobile

struct SqueezeRuleTests {
  private let hovering = CGPoint(x: 40, y: 60)
  private let tip = CGPoint(x: 300, y: 200)

  @Test("a squeeze clicks with the secondary button where the Pencil hovers")
  func hovers() {
    #expect(SqueezeRule.click(.secondaryClick, hovering: hovering, tip: tip) == hovering)
  }

  @Test("with no hover it clicks where the tip last was")
  func tipLast() {
    #expect(SqueezeRule.click(.secondaryClick, hovering: nil, tip: tip) == tip)
  }

  @Test("a squeeze set to run a shortcut or to do nothing does nothing here")
  func systemOwn() {
    #expect(SqueezeRule.click(.runShortcut, hovering: hovering, tip: tip) == nil)
    #expect(SqueezeRule.click(.ignore, hovering: hovering, tip: tip) == nil)
  }
}
