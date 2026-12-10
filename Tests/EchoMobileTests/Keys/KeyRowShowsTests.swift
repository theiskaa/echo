import EchoUI
import Testing

@testable import EchoMobile

struct KeyRowShowsTests {
  private let controlling = ViewerChromeState.studio(.controlling)

  private func shown(
    _ chrome: ViewerChromeState?,
    covered: Bool = false,
    asked: Bool = false,
    keyboardUp: Bool = false,
    last: LastInput? = nil,
    hardwareKeyboard: Bool = true,
    sending: Bool = true
  ) -> KeyRowShows.Shown {
    KeyRowShows.shown(
      chrome,
      covered: covered,
      asked: asked,
      keyboardUp: keyboardUp,
      last: last,
      hardwareKeyboard: hardwareKeyboard,
      sending: sending
    )
  }

  @Test("unplugging the keyboard brings the keys row back while controlling")
  func unplugged() {
    #expect(shown(controlling, last: .keyOrClick) == .hidden)
    #expect(shown(controlling, last: .keyOrClick, hardwareKeyboard: false) == .live)
    #expect(shown(controlling, hardwareKeyboard: false) == .live)
    #expect(shown(.studio(.watching), hardwareKeyboard: false) == .hidden)
  }

  @Test("plugging one in leaves the row until a hardware key is typed")
  func pluggedIn() {
    // Going, the keyboard leaves the screen as what was last used (StageInput.keyboardGone), so attached again the row
    // stays until a key on it.
    #expect(shown(controlling, last: .touch, hardwareKeyboard: true) == .live)
    #expect(shown(controlling, last: .keyOrClick, hardwareKeyboard: true) == .hidden)
  }

  @Test("touch while controlling shows the row")
  func touchShows() {
    #expect(shown(controlling, last: .touch) == .live)
    #expect(shown(controlling, keyboardUp: true) == .live)
  }

  @Test("a hardware key hides it unless the person asked for it")
  func hardwareHides() {
    #expect(shown(controlling, last: .keyOrClick) == .hidden)
    #expect(shown(controlling) == .hidden)
    #expect(shown(controlling, asked: true, last: .keyOrClick) == .live)
    #expect(shown(controlling, keyboardUp: true, last: .keyOrClick) == .live)
  }

  @Test("it never shows while watching or covered")
  func watchingOrCovered() {
    #expect(shown(.studio(.watching), asked: true, keyboardUp: true, last: .touch) == .hidden)
    #expect(shown(controlling, covered: true, asked: true, keyboardUp: true, last: .touch) == .hidden)
    #expect(shown(nil, asked: true, keyboardUp: true, last: .touch) == .hidden)
  }

  @Test("while input doesn't go to the Mac, as the window isn't key, it shows dimmed with its keys disabled")
  func notSending() {
    #expect(shown(controlling, asked: true, sending: false) == .dimmed)
  }

  @Test("while paused it shows with its keys disabled")
  func paused() {
    var chrome = controlling
    chrome.mode = .watching
    chrome.controlReturns = true
    chrome.dimmed = true
    #expect(shown(chrome, asked: true, sending: false) == .dimmed)
    chrome.controlReturns = false
    #expect(shown(chrome, asked: true, sending: false) == .hidden)
  }
}
