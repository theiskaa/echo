import EchoWire
import Testing

@testable import EchoViewer

struct SessionAsksTests {
  private static let small = Viewport(display: 1, width: 800, height: 600)
  private static let large = Viewport(display: 1, width: 1180, height: 820)

  @Test("a cap and focus wanted leave before the viewport, whichever was asked first")
  func capBeforeViewport() {
    var asks = SessionAsks()
    asks.resize(Self.large)
    asks.wantFocus(true)
    asks.cap(.thirty)
    #expect(Self.told(&asks) == [.frameCap(.thirty), .focusWanted(FocusWanted(true)), .viewport(Self.large)])
    #expect(Self.told(&asks).isEmpty)
  }

  @Test("only the newest viewport is told, once, and the same size asked again is told again")
  func newestViewport() {
    var asks = SessionAsks()
    asks.resize(Self.small)
    asks.resize(Self.large)
    #expect(Self.told(&asks) == [.viewport(Self.large)])
    asks.resize(Self.large)
    #expect(Self.told(&asks) == [.viewport(Self.large)])
  }

  @Test("the picture asked for again tells the last viewport again, unless a newer one waits, and none before one")
  func askAgain() {
    var asks = SessionAsks()
    asks.askAgain()
    #expect(Self.told(&asks).isEmpty)
    asks.resize(Self.small)
    #expect(Self.told(&asks) == [.viewport(Self.small)])
    asks.askAgain()
    #expect(Self.told(&asks) == [.viewport(Self.small)])
    asks.resize(Self.large)
    asks.askAgain()
    #expect(Self.told(&asks) == [.viewport(Self.large)])
  }

  @Test("a viewport given while the cap is on its way leaves in place of the one that waited")
  func newestTakenAtSend() {
    var asks = SessionAsks()
    asks.resize(Self.small)
    asks.cap(.thirty)
    #expect(asks.next() == .frameCap(.thirty))
    asks.resize(Self.large)
    #expect(asks.next() == .viewport(Self.large))
    #expect(asks.next() == nil)
  }

  @Test("a cap or focus the Mac already holds isn't told: 60 and no focus at first, then whatever it was told last")
  func heldIsNotTold() {
    var asks = SessionAsks()
    asks.cap(.sixty)
    asks.wantFocus(false)
    #expect(Self.told(&asks).isEmpty)
    asks.cap(.fifteen)
    asks.cap(.thirty)
    asks.wantFocus(true)
    #expect(Self.told(&asks) == [.frameCap(.thirty), .focusWanted(FocusWanted(true))])
    asks.cap(.thirty)
    asks.wantFocus(true)
    #expect(Self.told(&asks).isEmpty)
    asks.cap(.sixty)
    asks.wantFocus(false)
    #expect(Self.told(&asks) == [.frameCap(.sixty), .focusWanted(FocusWanted(false))])
  }

  @Test("the picture's sight is told on only when it changes")
  func sightChanges() {
    var asks = SessionAsks()
    var changed = asks.picture(visible: true)
    #expect(!changed && asks.pictureVisible)
    changed = asks.picture(visible: false)
    #expect(changed && !asks.pictureVisible)
    changed = asks.picture(visible: false)
    #expect(!changed)
  }

  // Everything to tell the Mac now, in order, as the session takes it one message at a time.
  private static func told(_ asks: inout SessionAsks) -> [ControlMessage] {
    var messages: [ControlMessage] = []
    while let message = asks.next() {
      messages.append(message)
    }
    return messages
  }
}
