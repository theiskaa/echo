import EchoUI
import Testing

@testable import EchoMobile

struct KeyRowShowsTests {
  @Test("touch while controlling shows the row")
  func touchShows() {
    let controlling = ViewerChromeState.studio(.controlling)
    #expect(KeyRowShows.shown(controlling, covered: false, asked: false, keyboardUp: false, last: .touch) == .live)
    #expect(KeyRowShows.shown(controlling, covered: false, asked: false, keyboardUp: true, last: nil) == .live)
  }

  @Test("a hardware key hides it unless the person asked for it")
  func hardwareHides() {
    let controlling = ViewerChromeState.studio(.controlling)
    let afterAKey = KeyRowShows.shown(controlling, covered: false, asked: false, keyboardUp: false, last: .keyOrClick)
    #expect(afterAKey == .hidden)
    #expect(KeyRowShows.shown(controlling, covered: false, asked: false, keyboardUp: false, last: nil) == .hidden)
    #expect(KeyRowShows.shown(controlling, covered: false, asked: true, keyboardUp: false, last: .keyOrClick) == .live)
    #expect(KeyRowShows.shown(controlling, covered: false, asked: false, keyboardUp: true, last: .keyOrClick) == .live)
  }

  @Test("it never shows while watching or covered")
  func watchingOrCovered() {
    let watching = ViewerChromeState.studio(.watching)
    let controlling = ViewerChromeState.studio(.controlling)
    #expect(KeyRowShows.shown(watching, covered: false, asked: true, keyboardUp: true, last: .touch) == .hidden)
    #expect(KeyRowShows.shown(controlling, covered: true, asked: true, keyboardUp: true, last: .touch) == .hidden)
    #expect(KeyRowShows.shown(nil, covered: false, asked: true, keyboardUp: true, last: .touch) == .hidden)
  }

  @Test("while paused it shows with its keys disabled")
  func paused() {
    var chrome = ViewerChromeState.studio(.controlling)
    chrome.mode = .watching
    chrome.controlReturns = true
    chrome.dimmed = true
    #expect(KeyRowShows.shown(chrome, covered: false, asked: true, keyboardUp: false, last: nil) == .dimmed)
    chrome.controlReturns = false
    #expect(KeyRowShows.shown(chrome, covered: false, asked: true, keyboardUp: false, last: nil) == .hidden)
  }
}
