import Testing

@testable import EchoUI

struct ViewerChromeStateTests {
  @Test("between the stops neither scale is chosen, and a Mac's chrome is never between")
  func between() {
    var chrome = PreviewStates.controlling
    #expect(!chrome.between)
    #expect(chrome.shownScale == chrome.scale)
    chrome.scale = .actual
    chrome.between = true
    #expect(chrome.shownScale == nil)
  }
}
