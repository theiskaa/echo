import Testing

@testable import EchoUI

struct RingPulseTests {
  @Test("a ring leaves the mark small and at its clearest, and widens as it fades")
  func widensAsItFades() {
    let start = RingPulse.at(0, ring: 0)
    #expect(start.scale == MainLayout.ringFrom)
    #expect(start.opacity == MainLayout.ringOpacity)
    let later = RingPulse.at(Motion.ringPulse / 2, ring: 0)
    #expect(later.scale > start.scale && later.scale < MainLayout.ringTo)
    #expect(later.opacity < start.opacity && later.opacity > 0)
  }

  @Test("each ring starts a stagger after the one before, unseen until then, and the same from there")
  func inTurn() {
    let early = Motion.ringStagger / 2
    #expect(RingPulse.at(early, ring: 1).opacity == 0)
    #expect(RingPulse.at(early, ring: 1).scale == MainLayout.ringFrom)
    let second = RingPulse.at(Motion.ringStagger + early, ring: 1)
    let first = RingPulse.at(early, ring: 0)
    #expect(abs(second.scale - first.scale) < 0.000_001)
    #expect(abs(second.opacity - first.opacity) < 0.000_001)
  }

  @Test("a ring at its widest is still clear of the words under the mark")
  func clearOfTheWords() {
    let widest = (MainLayout.rings + MainLayout.ringWidth) / 2 * MainLayout.ringTo
    #expect(widest < MainLayout.rings / 2 + MainLayout.connectingGap)
  }

  @Test("the introduction's rings at their widest are still clear of the letters of a page's title")
  func clearOfThePagesTitle() {
    // How far under its line's top the title's tallest letters start, at 28 pt: worked out from the font.
    let rise = 7.0
    for page in [
      IntroductionLayout.mac, IntroductionLayout.iPhone, IntroductionLayout.cover, IntroductionLayout.iPad,
      IntroductionLayout.inside,
    ] {
      let rings = page.small.side * (1 + IntroductionLayout.ringsPast * 2)
      let widest = (rings + MainLayout.ringWidth) / 2 * MainLayout.ringTo
      #expect(page.small.middle + widest < page.title + rise)
    }
  }

  @Test("a ring that has gone starts again from the mark")
  func again() {
    let again = RingPulse.at(Motion.ringPulse, ring: 0)
    #expect(again == RingPulse.at(0, ring: 0))
  }

  // Where each ring was before the rings took their run as a value, worked out apart from the app.
  @Test(
    "the connecting mark's rings are what they were",
    arguments: [
      (0.2, 0, 0.9039, 0.3272), (0.4, 0, 1.1072, 0.1781), (0.8, 0, 1.2825, 0.0495), (1.5, 0, 1.3494, 0.0005),
      (0.4, 1, 0.6, 0), (1, 1, 1.1545, 0.1434), (1.5, 2, 1.1354, 0.1574), (3, 2, 1.0578, 0.2143),
    ] as [(Double, Int, Double, Double)]
  )
  func connecting(elapsed: Double, ring: Int, scale: Double, opacity: Double) {
    let pulse = RingPulse.at(elapsed, ring: ring)
    #expect(abs(pulse.scale - scale) < 0.0001)
    #expect(abs(pulse.opacity - opacity) < 0.0001)
  }
}
