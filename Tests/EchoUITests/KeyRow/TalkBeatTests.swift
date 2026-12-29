import Testing

@testable import EchoUI

@MainActor
struct TalkBeatTests {
  @Test("the meter keeps the newest sounds it has room for, and still counts every one it travels by")
  func keepsNewest() {
    let beat = TalkBeat()
    beat.hear([1])
    beat.hear(Array(repeating: 0, count: TalkLayout.mostBars - 1))
    #expect(beat.bars.first == 1)
    beat.hear([1])
    #expect(beat.bars.count == TalkLayout.mostBars)
    #expect(beat.bars.first == 0)
    #expect(beat.bars.last == 1)
    #expect(beat.count == TalkLayout.mostBars + 1)
  }

  @Test("the meter's bars come into sight and leave it by fading, none cut at an end")
  func fadesAtEnds() {
    #expect(TalkLayout.ink(0, along: 200) == 0)
    #expect(TalkLayout.ink(200, along: 200) == 0)
    #expect(TalkLayout.ink(230, along: 200) == 0)
    #expect(TalkLayout.ink(120, along: 200) == TalkLayout.barInk)
  }

  @Test("quiet speech already shows on the meter, a silent room doesn't, and nothing passes its top")
  func loudness() {
    #expect(TalkLayout.bar(0) == 0)
    #expect(TalkLayout.bar(0.004) == 0)
    #expect(TalkLayout.bar(0.02) > 0.2)
    #expect(TalkLayout.bar(0.3) < 1)
    #expect(TalkLayout.bar(1) == 1)
  }
}
