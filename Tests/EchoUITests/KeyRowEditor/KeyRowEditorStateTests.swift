import Testing

@testable import EchoUI

struct KeyRowEditorStateTests {
  @Test("the line under the row says every key fits only where nothing scrolls, and that the middle scrolls otherwise")
  func line() {
    let editor = PreviewStates.keyRowEditor
    #expect(editor.line(for: .fits) == editor.fits)
    #expect(editor.line(for: .threeCards) == editor.scrolls)
    #expect(editor.line(for: .twoCards) == editor.scrolls)
    #expect(editor.fits != editor.scrolls)
  }
}
