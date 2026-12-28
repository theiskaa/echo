import Testing

@testable import EchoUI

struct DragSilenceTests {
  @Test("a key counts as let go after one while with no word of it since the last, and shows again after another")
  func letGoThenShown() {
    var silence = DragSilence(heard: 3)
    #expect(silence.lasted(heard: 5, isHeld: true) == .stillDragged)
    #expect(silence.lasted(heard: 5, isHeld: true) == .letsGo)
    #expect(silence.lasted(heard: 5, isHeld: false) == .shows)
  }
}
