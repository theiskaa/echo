import CoreGraphics
import EchoUI
import Testing

@testable import EchoMobile

struct SettledChromeTests {
  // A link that drops and comes back: the live picture, the picture paused, the new session waiting for its first
  // frame, paused again, and live again.
  private func flapping(_ mode: ViewerMode) -> [ViewerChromeState] {
    let live = ViewerChromeState.studio(mode)
    let paused = ViewerChromeState.studio(mode) { .reconnecting($0) }
    let waiting = ViewerChromeState.studio(mode, pictureShown: false, waitShown: false) { .connected($0) }
    return [live, paused, waiting, paused, waiting, live]
  }

  // The room's chrome at each step, as the stage keeps the last that settled it.
  private func rooms(_ steps: [ViewerChromeState]) -> [ViewerChromeState?] {
    var settled: ViewerChromeState?
    return steps.map { now in
      if SettledChrome.settles(now) {
        settled = now
      }
      return SettledChrome.room(now, settled: settled)
    }
  }

  @Test("a link that drops and comes back over and over leaves the room as the live picture had it")
  func flaps() {
    for mode in [ViewerMode.watching, .controlling] {
      let live = ViewerChromeState.studio(mode)
      let rooms = rooms(flapping(mode))
      #expect(rooms.allSatisfy { $0 == live })
    }
  }

  @Test("the keys row keeps its place through a reconnect while controlling, dimmed till the picture is live")
  func rowHolds() {
    let shown = rooms(flapping(.controlling))
      .enumerated()
      .map { step, chrome in
        KeyRowShown.of(chrome, covered: false, keys: .always, helps: true, sending: step == .zero || step == 5)
      }
    #expect(shown == [.live, .dimmed, .dimmed, .dimmed, .dimmed, .live])
  }

  @Test("where a trackpad stands under the picture, the keys row keeps its place watching and controlling alike")
  func rowOverThePad() {
    let watching = ViewerChromeState.studio(.watching)
    let controlling = ViewerChromeState.studio(.controlling)
    let over = { (chrome: ViewerChromeState, sending: Bool) in
      KeyRowShown.of(chrome, covered: false, keys: .always, helps: true, sending: sending, deck: true)
    }
    #expect(over(watching, false) == .watching)
    #expect(over(controlling, true) == .live)
    #expect(KeyRowShown.of(watching, covered: false, keys: .always, helps: true, sending: false) == .hidden)
  }

  @Test("in Trackpad mode a link that drops and comes back leaves the picture, the row and the pad where they stood")
  func roomHolds() throws {
    let whole = CGSize(width: 402, height: 760)
    let display = CGSize(width: 2880, height: 1800)
    for mode in [ViewerMode.watching, .controlling] {
      let frames = rooms(flapping(mode))
        .enumerated()
        .map { step, chrome in
          let sending = mode == .controlling && (step == .zero || step == 5)
          let shown = KeyRowShown.of(chrome, covered: false, keys: .always, helps: true, sending: sending, deck: true)
          let room = PictureRoom(whole: whole, row: shown == .hidden ? nil : row, deck: true)
          let picture = room.fitted(display: display)
          return [picture, DeckRule.frame(in: room.fitting, picture: picture, cover: room.cover)]
        }
      let first = try #require(frames.first)
      #expect(first[1] != nil)
      #expect(frames.allSatisfy { $0 == first })
    }
  }

  // The keys row's height on a phone.
  private let row: CGFloat = 52

  @Test("a visit that ends, or a wait the window names, changes the room")
  func endsChange() {
    let live = ViewerChromeState.studio(.controlling)
    let named = ViewerChromeState.studio(.controlling, pictureShown: false) { .connected($0) }
    #expect(named.message != nil)
    #expect(SettledChrome.room(named, settled: live) == named)
    #expect(SettledChrome.room(nil, settled: live) == nil)
  }
}
