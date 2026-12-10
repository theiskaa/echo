import CoreGraphics
import Testing

@testable import EchoMobile

struct KeyInkReaderTests {
  @Test("⌃ sits high in its line, as a caret does, so it is set down")
  func controlSetDown() {
    #expect(KeyInkReader.of("⌃", size: 20).offset > 2)
  }

  @Test("a word with no letter that rises sits low, so it is set up; one with capitals sits near the middle")
  func words() {
    #expect(KeyInkReader.of("esc", size: 13).offset < -0.5)
    #expect(KeyInkReader.of("more", size: 13).offset < -0.5)
    #expect(abs(KeyInkReader.of("F12", size: 13).offset) < 0.5)
  }

  @Test("a word with a space is read as two lines, its ink taller than one line's")
  func twoLines() {
    #expect(KeyInkReader.of("page down", size: 13).height > KeyInkReader.of("page", size: 13).height * 1.5)
  }

  @Test("the ink grows with the size")
  func grows() {
    #expect(KeyInkReader.of("⌘", size: 30).height > KeyInkReader.of("⌘", size: 20).height)
  }
}
