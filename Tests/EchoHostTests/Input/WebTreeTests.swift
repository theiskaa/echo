import Testing

@testable import EchoHost

struct WebTreeTests {
  @Test("an app with Electron's framework is an Electron app, whatever else it holds")
  func electron() {
    let tree = WebTree(frameworks: ["Squirrel.framework", "Electron Framework.framework"]) { _ in true }
    #expect(tree == .electron)
  }

  @Test("an app with a framework holding Chromium's crash handler is a Chromium browser, whatever it is named")
  func browser() {
    let tree = WebTree(frameworks: ["Sparkle.framework", "Helium Framework.framework"]) {
      $0 == "Helium Framework.framework"
    }
    #expect(tree == .browser)
  }

  @Test("an app with neither, or no frameworks at all, is not asked")
  func neither() {
    #expect(WebTree(frameworks: ["Sparkle.framework"]) { _ in false } == nil)
    #expect(WebTree(frameworks: []) { _ in true } == nil)
  }
}
