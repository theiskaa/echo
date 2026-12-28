import CoreGraphics
import Testing

@testable import EchoUI

struct PadStatsLayoutTests {
  private let pad = CGRect(x: 0, y: 0, width: 386, height: 418)

  @Test("the stats stand on a pad tall enough for them, never beside the trackpad's lesson, and on no pad there isn't")
  func onPad() {
    for brief in [false, true] {
      #expect(PadStatsLayout.onPad(pad, brief: brief, lesson: false, at: .large))
      #expect(!PadStatsLayout.onPad(pad, brief: brief, lesson: true, at: .large))
      #expect(!PadStatsLayout.onPad(nil, brief: brief, lesson: false, at: .large))
      let short = CGRect(x: 0, y: 0, width: 386, height: PadStatsLayout.leastPad(brief: brief, at: .large) - 1)
      #expect(!PadStatsLayout.onPad(short, brief: brief, lesson: false, at: .large))
    }
  }

  @Test("the stats' values are tried at the person's text size first, then smaller, and never past the card's largest")
  func sizes() {
    #expect(PadStatsLayout.sizes(at: .large).first == .large)
    #expect(PadStatsLayout.sizes(at: .accessibility5).first == PadStatsLayout.largestText)
    #expect(PadStatsLayout.sizes(at: .large).last == .xSmall)
  }

  @Test("while the person watches, room is kept under the stats for the pad's words, and more for Take Control")
  func below() {
    #expect(PadStatsLayout.below(watching: false, take: false) == .zero)
    let words = PadStatsLayout.below(watching: true, take: false)
    #expect(words > .zero)
    #expect(PadStatsLayout.below(watching: true, take: true) > words)
  }

  @Test("the cards at the pad's top stand together as tall as each and the gap between them")
  func cards() {
    #expect(PadStatsLayout.cards(nil, nil) == nil)
    #expect(PadStatsLayout.cards(200, nil) == 200)
    #expect(PadStatsLayout.cards(nil, 54) == 54)
    #expect(PadStatsLayout.cards(200, nil, 54) == 254 + CornerCardLayout.noteGap)
    #expect(PadStatsLayout.cards(200, 100, 54) == 354 + CornerCardLayout.noteGap * 2)
  }
}
