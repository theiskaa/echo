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
    #expect(asks.take() == [.frameCap(.thirty), .focusWanted(FocusWanted(true)), .viewport(Self.large)])
    #expect(asks.take().isEmpty)
  }

  @Test("only the newest viewport is told, once, and the same size asked again is told again")
  func newestViewport() {
    var asks = SessionAsks()
    asks.resize(Self.small)
    asks.resize(Self.large)
    #expect(asks.take() == [.viewport(Self.large)])
    asks.resize(Self.large)
    #expect(asks.take() == [.viewport(Self.large)])
  }

  @Test("a cap or focus the Mac already holds isn't told: 60 and no focus at first, then whatever it was told last")
  func heldIsNotTold() {
    var asks = SessionAsks()
    asks.cap(.sixty)
    asks.wantFocus(false)
    #expect(asks.take().isEmpty)
    asks.cap(.fifteen)
    asks.cap(.thirty)
    asks.wantFocus(true)
    #expect(asks.take() == [.frameCap(.thirty), .focusWanted(FocusWanted(true))])
    asks.cap(.thirty)
    asks.wantFocus(true)
    #expect(asks.take().isEmpty)
    asks.cap(.sixty)
    asks.wantFocus(false)
    #expect(asks.take() == [.frameCap(.sixty), .focusWanted(FocusWanted(false))])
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
}
