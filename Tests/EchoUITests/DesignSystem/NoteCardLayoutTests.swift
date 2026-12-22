import CoreGraphics
import Testing

@testable import EchoUI

struct NoteCardLayoutTests {
  private let pad = CGRect(x: 0, y: 240, width: 380, height: NoteCardLayout.leastPad)

  @Test("a visit's notes stand on a pad tall enough for one and a finger, and never over the trackpad's lesson")
  func onPad() {
    #expect(NoteCardLayout.onPad(pad, taken: .zero, lesson: false))
    #expect(!NoteCardLayout.onPad(pad, taken: .zero, lesson: true))
    #expect(!NoteCardLayout.onPad(nil, taken: .zero, lesson: false))
    // Over Echo's own keyboard a phone's pad is a strip.
    var short = pad
    short.size.height = NoteCardLayout.leastPad - 1
    #expect(!NoteCardLayout.onPad(short, taken: .zero, lesson: false))
  }
}
