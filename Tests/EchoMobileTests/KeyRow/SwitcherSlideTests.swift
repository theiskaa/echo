import CoreGraphics
import Testing

@testable import EchoMobile

struct SwitcherSlideTests {
  @Test("a slide steps once for each forty points across, right on and left back")
  func steps() {
    var slide = SwitcherSlide()
    #expect(slide.slid(by: 39) == 0)
    #expect(slide.slid(by: 1) == 1)
    #expect(slide.slid(by: 85) == 2)
    #expect(slide.slid(by: -10) == 0)
    #expect(slide.slid(by: -40) == -1)
    #expect(slide.slid(by: -120) == -3)
  }

  @Test("what a stroke slid short of a step goes on within it, and the next stroke counts afresh")
  func strokes() {
    var slide = SwitcherSlide()
    #expect(slide.slid(by: 30) == 0)
    #expect(slide.slid(by: 20) == 1)
    #expect(slide.slid(by: 20) == 0)
    slide.strokeEnded()
    #expect(slide.slid(by: 30) == 0)
  }
}
