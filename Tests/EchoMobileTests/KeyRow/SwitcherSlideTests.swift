import CoreGraphics
import Testing

@testable import EchoMobile

struct SwitcherSlideTests {
  @Test("a slide steps once for each forty points across, right on and left back")
  func steps() {
    var slide = SwitcherSlide(landed: .zero)
    #expect(slide.slid(by: 39) == 0)
    #expect(slide.slid(by: 1) == 1)
    #expect(slide.slid(by: 85) == 2)
    #expect(slide.slid(by: -10) == 0)
    #expect(slide.slid(by: -40) == -1)
    #expect(slide.slid(by: -120) == -3)
  }

  @Test("what a stroke slid short of a step goes on within it, and the next stroke counts afresh")
  func strokes() {
    var slide = SwitcherSlide(landed: .zero)
    #expect(slide.slid(by: 30) == 0)
    #expect(slide.slid(by: 20) == 1)
    #expect(slide.slid(by: 20) == 0)
    slide.strokeEnded()
    #expect(slide.slid(by: 30) == 0)
  }

  @Test("a tap leaves the switcher showing, and a hold or any slide on the pad, even short of a step, switches")
  func switches() {
    let tap = SwitcherSlide(landed: .seconds(1))
    #expect(!tap.switches(at: .seconds(1) + .milliseconds(100)))
    #expect(tap.switches(at: .seconds(1) + .milliseconds(500)))
    var short = SwitcherSlide(landed: .seconds(1))
    #expect(short.slid(by: 35) == 0)
    #expect(short.switches(at: .seconds(1) + .milliseconds(100)))
  }
}
