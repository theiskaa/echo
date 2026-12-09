import CoreGraphics
import Testing

@testable import EchoMobile

@MainActor
struct SceneFillTests {
  private let screen = CGSize(width: 1373, height: 954)

  @Test("a window as large as its screen fills it")
  func asLargeFills() {
    #expect(SceneFill.fills(window: screen, screen: screen))
    let turned = CGSize(width: screen.height, height: screen.width)
    #expect(SceneFill.fills(window: turned, screen: turned))
  }

  @Test("a smaller window doesn't")
  func smallerDoesNot() {
    #expect(!SceneFill.fills(window: CGSize(width: 967, height: 657), screen: screen))
    let besideAnotherApp = CGSize(width: screen.width / 2, height: screen.height)
    #expect(!SceneFill.fills(window: besideAnotherApp, screen: screen))
  }
}
