import EchoWire
import Testing

struct FocusCaretTests {
  private let window = Region(x: 10_000, y: 5_000, width: 30_000, height: 30_000)

  @Test("a caret off the focused window, as an older Mac tells for a field just focused, is no place to zoom to")
  func offWindow() {
    let corner = Region(x: 0, y: 0, width: 1, height: 1)
    #expect(Focus(window: window, caret: corner, field: .text).placedCaret == nil)
  }

  @Test("a caret in the focused window, or with no window told, is the caret")
  func inWindow() {
    let caret = Region(x: 20_000, y: 9_000, width: 40, height: 400)
    #expect(Focus(window: window, caret: caret, field: .text).placedCaret == caret)
    #expect(Focus(window: nil, caret: caret, field: .text).placedCaret == caret)
  }
}
