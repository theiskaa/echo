import EchoWire
import Testing

@testable import EchoViewer

struct SessionAsksTests {
  private static let small = Viewport(display: 1, width: 800, height: 600)
  private static let large = Viewport(display: 1, width: 1180, height: 820)

  // A viewport as it goes out, with its number in the session.
  private static func numbered(_ viewport: Viewport, _ ask: UInt32) -> ControlMessage {
    var numbered = viewport
    numbered.ask = ask
    return .viewport(numbered)
  }

  @Test("a cap and focus wanted leave before the viewport, whichever was asked first")
  func capBeforeViewport() {
    var asks = SessionAsks()
    asks.resize(Self.large)
    asks.wantFocus(true)
    asks.cap(.thirty)
    #expect(Self.told(&asks) == [.frameCap(.thirty), .focusWanted(FocusWanted(true)), Self.numbered(Self.large, 1)])
    #expect(Self.told(&asks).isEmpty)
  }

  @Test("only the newest viewport is told, once, and the same size asked again is told again, at its own number")
  func newestViewport() {
    var asks = SessionAsks()
    asks.resize(Self.small)
    asks.resize(Self.large)
    #expect(Self.told(&asks) == [Self.numbered(Self.large, 2)])
    #expect(asks.resize(Self.large) == 2)
    #expect(Self.told(&asks) == [Self.numbered(Self.large, 2)])
  }

  @Test("a viewport given again while it waits keeps its number, and one back to an earlier size gets a new one")
  func sameAgain() {
    var asks = SessionAsks()
    asks.resize(Self.small)
    #expect(asks.resize(Self.small) == 1)
    #expect(Self.told(&asks) == [Self.numbered(Self.small, 1)])
    asks.resize(Self.large)
    #expect(asks.resize(Self.small) == 3)
    #expect(Self.told(&asks) == [Self.numbered(Self.small, 3)])
  }

  @Test("each viewport given is numbered one higher than the one before, which the Mac's start for it says")
  func numbers() {
    var asks = SessionAsks()
    #expect(asks.resize(Self.small) == 1)
    #expect(asks.resize(Self.large) == 2)
    #expect(Self.told(&asks) == [Self.numbered(Self.large, 2)])
    #expect(asks.resize(Self.small) == 3)
    #expect(Self.told(&asks) == [Self.numbered(Self.small, 3)])
  }

  @Test(
    "the picture asked for again tells the last viewport again, its number too, unless a newer one waits, and none before one"
  )
  func askAgain() {
    var asks = SessionAsks()
    asks.askAgain()
    #expect(Self.told(&asks).isEmpty)
    asks.resize(Self.small)
    #expect(Self.told(&asks) == [Self.numbered(Self.small, 1)])
    asks.askAgain()
    #expect(Self.told(&asks) == [Self.numbered(Self.small, 1)])
    asks.resize(Self.large)
    asks.askAgain()
    #expect(Self.told(&asks) == [Self.numbered(Self.large, 2)])
  }

  @Test("a viewport given while the cap is on its way leaves in place of the one that waited")
  func newestTakenAtSend() {
    var asks = SessionAsks()
    asks.resize(Self.small)
    asks.cap(.thirty)
    #expect(asks.next() == .frameCap(.thirty))
    asks.resize(Self.large)
    #expect(asks.next() == Self.numbered(Self.large, 2))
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

  @Test("a picture that can't be seen is asked for at 15 a second, and at the cap given, even meanwhile, once it can")
  func unseenIsCapped() {
    var asks = SessionAsks()
    _ = asks.picture(visible: false)
    #expect(Self.told(&asks) == [.frameCap(.fifteen)])
    asks.cap(.thirty)
    #expect(Self.told(&asks).isEmpty)
    _ = asks.picture(visible: true)
    #expect(Self.told(&asks) == [.frameCap(.thirty)])
  }

  // Everything to tell the Mac now, in order, as the session takes it one message at a time.
  private static func told(_ asks: inout SessionAsks) -> [ControlMessage] {
    var messages: [ControlMessage] = []
    while let message = asks.next() {
      messages.append(message)
    }
    return messages
  }

  @Test("another display's viewport waits while a drop's place is held, and goes once it isn't; the same one's goes")
  func anotherDisplayWaitsForADrop() {
    var asks = SessionAsks()
    let other = Viewport(display: 2, width: 800, height: 600)
    asks.resize(Self.small)
    #expect(Self.told(&asks) == [Self.numbered(Self.small, 1)])
    asks.resize(other)
    #expect(asks.next(holdingDisplay: true) == nil)
    asks.resize(Self.large)
    #expect(asks.next(holdingDisplay: true) == Self.numbered(Self.large, 3))
    asks.resize(other)
    #expect(asks.next(holdingDisplay: true) == nil)
    #expect(asks.next() == Self.numbered(other, 4))
  }

  @Test("what can be opened by name is asked only of a Mac that welcomed again, the newest ask alone, and once")
  func thingsWaitForTheWelcome() {
    var asks = SessionAsks()
    asks.askThings(ThingsWanted(ask: 1, commands: true))
    asks.askThings(ThingsWanted(ask: 2, commands: false))
    #expect(Self.told(&asks).isEmpty)
    asks.welcomeAgain()
    #expect(Self.told(&asks) == [.thingsWanted(ThingsWanted(ask: 2, commands: false))])
    #expect(Self.told(&asks).isEmpty)
  }
}
