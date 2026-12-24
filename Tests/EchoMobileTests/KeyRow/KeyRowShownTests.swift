import EchoUI
import Testing

@testable import EchoMobile

struct KeyRowShownTests {
  private let controlling = ViewerChromeState.studio(.controlling)

  private func shown(
    _ chrome: ViewerChromeState?,
    covered: Bool = false,
    keys: ShowKeys = .automatically,
    keyboardUp: Bool = false,
    last: LastInput? = nil,
    hardwareKeyboard: Bool = true,
    sending: Bool = true
  ) -> KeyRowShown {
    KeyRowShown.of(
      chrome,
      covered: covered,
      keys: keys,
      helps: KeyRowShown.helps(keyboardUp: keyboardUp, last: last, hardwareKeyboard: hardwareKeyboard),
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

  @Test("with a keyboard attached and nothing touched since, the row stays away")
  func pluggedIn() {
    #expect(shown(controlling, hardwareKeyboard: true) == .hidden)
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
    #expect(shown(controlling, keys: .always, last: .keyOrClick) == .live)
    #expect(shown(controlling, keyboardUp: true, last: .keyOrClick) == .live)
  }

  @Test("Never hides it whatever was last used, with the on-screen keyboard up and no hardware keyboard too")
  func never() {
    #expect(shown(controlling, keys: .never, keyboardUp: true, last: .touch, hardwareKeyboard: false) == .hidden)
    #expect(shown(controlling, keys: .never, sending: false) == .hidden)
  }

  @Test("it never shows while watching or covered")
  func watchingOrCovered() {
    #expect(shown(.studio(.watching), keys: .always, keyboardUp: true, last: .touch) == .hidden)
    #expect(shown(controlling, covered: true, keys: .always, keyboardUp: true, last: .touch) == .hidden)
    #expect(shown(nil, keys: .always, keyboardUp: true, last: .touch) == .hidden)
  }

  @Test("over a trackpad while watching it waits for control, and never on a Mac that lets this device only watch")
  func watchingOverThePad() {
    var watching = ViewerChromeState.studio(.watching)
    for sending in [false, true] {
      let shown = KeyRowShown.of(watching, covered: false, keys: .always, helps: true, sending: sending, deck: true)
      #expect(shown == .waiting)
    }
    #expect(KeyRowShown.of(watching, covered: false, keys: .never, helps: true, sending: false, deck: true) == .hidden)
    #expect(KeyRowShown.of(controlling, covered: false, keys: .always, helps: true, sending: true, deck: true) == .live)
    watching.canControl = false
    #expect(KeyRowShown.of(watching, covered: false, keys: .always, helps: true, sending: false, deck: true) == .hidden)
  }

  @Test("while input doesn't go to the Mac, as the window isn't key, it shows dimmed with its keys disabled")
  func notSending() {
    #expect(shown(controlling, keys: .always, sending: false) == .dimmed)
  }

  @Test("while paused it shows with its keys disabled")
  func paused() {
    var chrome = controlling
    chrome.mode = .watching
    chrome.controlReturns = true
    chrome.dimmed = true
    #expect(shown(chrome, keys: .always, sending: false) == .dimmed)
    chrome.controlReturns = false
    #expect(shown(chrome, keys: .always, sending: false) == .hidden)
  }
}
