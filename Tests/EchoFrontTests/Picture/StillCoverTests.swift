import EchoTestSupport
import EchoWire
import Testing

@testable import EchoFront

struct StillCoverTests {
  // Parts of the display a zoom shows: small, in each corner and the middle, and tall as a phone's.
  private static let parts: [Region] = [
    Region(x: 26_000, y: 20_000, width: 9_000, height: 14_000),
    Region(x: 0, y: 0, width: 20_000, height: 30_000),
    Region(x: 45_000, y: 35_000, width: 20_535, height: 30_535),
    Region(x: 30_000, y: 0, width: 12_000, height: 65_535),
  ]
  .compactMap { $0 }

  @Test("coming back from a part to Fit keeps the whole picture under the part until the new whole picture shows")
  func returnToFitStaysCovered() {
    var script = Self.atFit()
    script.start(Self.parts[0])
    script.draw()
    script.fadeEnds()
    #expect(script.uncovered == 0)
    script.start(nil)
    #expect(script.uncovered == 0)
    script.draw()
    #expect(script.uncovered == 0)
    script.fadeEnds()
    #expect(script.uncovered == 0)
    #expect(!script.cover.showsWhole)
    #expect(script.cover.before == nil)
  }

  @Test("a zoom reversed before the new part draws, or while it fades in, leaves nothing uncovered")
  func reversalsStayCovered() {
    var script = Self.atFit()
    script.start(Self.parts[0])
    script.start(nil)
    #expect(script.uncovered == 0)
    script.start(Self.parts[1])
    script.draw()
    #expect(script.uncovered == 0)
    script.start(nil)
    #expect(script.uncovered == 0)
    script.draw()
    script.start(Self.parts[2])
    #expect(script.uncovered == 0)
    script.draw()
    script.fadeEnds()
    #expect(script.uncovered == 0)
  }

  @Test("across many scripted reversals and failed stills, nothing of the display is ever left uncovered")
  func manyReversalsStayCovered() {
    var random = SeededRandom(seed: 0x5EED)
    var script = Self.atFit()
    var worstAge = 0
    var uncoveredSteps = 0
    var starts = 0
    for _ in 0..<2_000 {
      switch random.next() % 10 {
      case 0, 1, 2:
        let part = random.next() % 3 == 0 ? nil : Self.parts[Int(random.next() % UInt64(Self.parts.count))]
        script.start(part, fails: random.next() % 6 == 0)
        starts += 1
      case 3, 4, 5, 6:
        script.draw()
      default:
        script.fadeEnds()
      }
      if script.uncovered > 0 {
        uncoveredSteps += 1
      }
      if script.cover.live != .shown, let age = script.stillAge {
        worstAge = max(worstAge, age)
      }
    }
    #expect(starts > 100)
    #expect(uncoveredSteps == 0, "\(uncoveredSteps) steps of \(starts) starts left part of the display uncovered")
    #expect(worstAge > 0)
  }

  @Test("a still that can't be made keeps the last good cover in place")
  func failedStillKeepsCover() {
    var script = Self.atFit()
    script.start(Self.parts[0])
    script.draw()
    script.start(Self.parts[1])
    let before = script.cover.before
    script.start(Self.parts[2], fails: true)
    #expect(script.cover.before?.still == before?.still)
    #expect(script.cover.showsWhole)
    #expect(script.uncovered == 0)
  }

  @Test("a still that can't be made at Fit leaves the last whole picture to cover the swap")
  func failedStillAtFitKeepsWhole() {
    var script = Self.atFit()
    script.start(Self.parts[0])
    script.draw()
    script.fadeEnds()
    script.start(nil)
    script.draw()
    script.fadeEnds()
    script.start(Self.parts[1], fails: true)
    #expect(script.cover.showsWhole)
    #expect(script.uncovered == 0)
  }

  @Test("once fresh pictures of the whole display show fully, the whole picture no longer shows")
  func wholeGoesOnceCovered() {
    var script = Self.atFit()
    script.start(Self.parts[0])
    script.draw()
    script.fadeEnds()
    #expect(script.cover.showsWhole)
    script.start(nil)
    script.draw()
    #expect(script.cover.showsWhole)
    script.fadeEnds()
    #expect(!script.cover.showsWhole)
  }

  @Test("letting go, as the display or the visit goes, leaves no still and shows the layer")
  func forgettingClearsAll() {
    var script = Self.atFit()
    script.start(Self.parts[0])
    script.draw()
    script.start(Self.parts[1])
    var cover = script.cover
    cover.forget()
    #expect(cover.whole == nil)
    #expect(cover.before == nil)
    #expect(!cover.showsWhole)
    #expect(cover.live == .shown)
  }

  @Test("a visit begun with nothing standing carries nothing on, so its first whole picture stays")
  func freshVisitCarriesNothing() {
    var cover = StillCover<Int>()
    cover.carryOn()
    cover.stand(1, region: nil)
    cover.faded(cover.firstDrawn())
    cover.place(Self.parts[0])
    #expect(cover.whole == 1)
    #expect(cover.showsWhole)
  }

  @Test("a fade overtaken by a newer still leaves that still standing")
  func overtakenFadeLeavesStill() {
    var cover = StillCover<Int>()
    cover.stand(1, region: Self.parts[0])
    let first = cover.firstDrawn()
    cover.stand(2, region: Self.parts[1])
    cover.faded(first)
    #expect(cover.before?.still == 2)
    #expect(cover.live == .hidden)
  }

  @Test("stills of the session before cover until the new session's first picture shows fully, then go")
  func carriedStillsGo() {
    var script = Self.atFit()
    script.start(Self.parts[0])
    script.draw()
    script.fadeEnds()
    script.carryOn()
    #expect(script.cover.showsWhole)
    script.start(Self.parts[1])
    #expect(script.uncovered == 0)
    script.draw()
    #expect(script.cover.showsWhole)
    script.fadeEnds()
    #expect(script.cover.whole == nil)
    #expect(script.cover.before == nil)
  }

  @Test("a whole picture that waited for its part lies under it, and leaves the sharp part before standing")
  func wholeThatNeverShowed() {
    var cover = StillCover<Int>()
    cover.stand(1, region: Self.parts[0])
    cover.stand(2, region: nil, showed: false)
    #expect(cover.before?.still == 1)
    #expect(cover.whole == 2)
    // A later one that never showed takes the place of none of this session.
    cover.stand(3, region: nil, showed: false)
    #expect(cover.whole == 2)
  }

  @Test("the new session's first whole picture stays as the stills of the session before go")
  func newSessionsWholeStays() {
    for showed in [true, false] {
      var cover = StillCover<Int>()
      cover.stand(1, region: nil)
      cover.carryOn()
      cover.stand(2, region: nil, showed: showed, isNew: true)
      cover.faded(cover.firstDrawn())
      #expect(cover.whole == 2)
    }
  }

  @Test("across many scripted zooms and display switches, no picture of a display before ever shows on the next")
  func switchesShowNothingOfTheDisplayBefore() {
    var random = SeededRandom(seed: 0xD15C)
    var script = Self.atFit()
    var switches = 0
    var otherSteps = 0
    var shownAfterSwitch = 0
    for _ in 0..<2_000 {
      switch random.next() % 12 {
      case 0:
        script.switchDisplay()
        switches += 1
      case 1, 2, 3:
        let part = random.next() % 3 == 0 ? nil : Self.parts[Int(random.next() % UInt64(Self.parts.count))]
        script.start(part, fails: random.next() % 6 == 0)
      case 4, 5, 6, 7:
        script.draw()
      default:
        script.fadeEnds()
      }
      if script.otherDisplayCells > 0 {
        otherSteps += 1
      }
      if script.display > 1, script.cover.live == .shown {
        shownAfterSwitch += 1
      }
    }
    #expect(switches > 100)
    #expect(otherSteps == 0, "\(otherSteps) steps showed a picture of a display switched from")
    #expect(shownAfterSwitch > 0)
  }

  // A script whose first generation shows the whole display, drawn and faded in.
  private static func atFit() -> CoverScript {
    var script = CoverScript()
    script.start(nil)
    script.draw()
    script.fadeEnds()
    return script
  }
}
