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

  @Test("a ring that has gone starts again from the mark")
  func again() {
    let again = RingPulse.at(Motion.ringPulse, ring: 0)
    #expect(again == RingPulse.at(0, ring: 0))
  }
}
