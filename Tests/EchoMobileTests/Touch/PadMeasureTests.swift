import EchoWire
import Testing

@testable import EchoMobile

struct PadMeasureTests {
  private let landed = Duration.seconds(10)

  @Test("a stroke's line says when the pointer first moved, what was decided and when, and how far it went")
  func strokeLine() throws {
    var measure = PadMeasure()
    measure.landed(.pointer(Click.primary), at: landed)
    measure.moved(by: 3, at: landed + .milliseconds(20))
    measure.decided(.move, at: landed + .milliseconds(25))
    measure.moved(by: 4, at: landed + .milliseconds(33))
    let lifted = measure.lifted(at: landed + .milliseconds(120))
    let line = try #require(lifted)
    #expect(line.hasPrefix("run=trackpad side=pad stroke=pad fingers=1 "))
    #expect(line.contains(" afterTap=- first=20 decided=move@25 travel=7 wobble=0.0 apart=- lifted=120 "))
  }

  @Test("a stroke's line says the widest its finger wobbled at a rest")
  func wobbleLine() throws {
    var measure = PadMeasure()
    measure.landed(.pointer(Click.primary), at: landed)
    measure.rested(wobbling: 0.34)
    let lifted = measure.lifted(at: landed + .milliseconds(400))
    let line = try #require(lifted)
    #expect(line.contains(" wobble=0.3 "))
  }

  @Test("a stroke's line says how far apart two fingers began, and whether they scrolled or pinched")
  func pairLine() throws {
    var measure = PadMeasure()
    measure.landed(.pointer(Click.primary), at: landed)
    measure.landed(.pointer(Click.primary), at: landed + .milliseconds(20))
    measure.paired(apart: 31.24)
    measure.paired(apart: 34)
    measure.decided(.pinch, at: landed + .milliseconds(60))
    let lifted = measure.lifted(at: landed + .milliseconds(300))
    let line = try #require(lifted)
    #expect(line.contains(" fingers=2 "))
    #expect(line.contains(" decided=pinch@60 "))
    #expect(line.contains(" apart=31.2 "))
  }

  @Test("a shape's line says how long after the last move sent it arrived, or that none was")
  func shapeLine() {
    var measure = PadMeasure()
    #expect(measure.shaped(.iBeam, at: landed) == "run=trackpad side=shape shape=iBeam afterMove=-")
    measure.landed(.pointer(Click.primary), at: landed)
    measure.sent(at: landed + .milliseconds(10))
    _ = measure.lifted(at: landed + .milliseconds(40))
    let line = measure.shaped(.resizeLeftRight, at: landed + .milliseconds(95))
    #expect(line == "run=trackpad side=shape shape=resizeLeftRight afterMove=85")
  }

  @Test("a stroke after a tap says how long after the tap's lift it landed, and a second finger counts")
  func afterTap() throws {
    var measure = PadMeasure()
    measure.landed(.pointer(Click.primary), at: landed)
    measure.decided(.tap, at: landed + .milliseconds(80))
    _ = measure.lifted(at: landed + .milliseconds(80))
    measure.landed(.pointer(Click.primary), at: landed + .milliseconds(230))
    measure.landed(.pointer(Click.primary), at: landed + .milliseconds(240))
    let lifted = measure.lifted(at: landed + .milliseconds(300))
    let line = try #require(lifted)
    #expect(line.contains(" fingers=2 "))
    #expect(line.contains(" afterTap=150 first=- decided=nothing@70 "))
  }

  @Test("a coast's line counts its steps and says what ended it, once")
  func coastLine() throws {
    var measure = PadMeasure()
    measure.coasted(at: landed)
    measure.coasted(at: landed + .milliseconds(16))
    let ended = measure.coastEnded(.brake, at: landed + .milliseconds(20))
    let line = try #require(ended)
    #expect(line.hasPrefix("run=trackpad side=coast steps=2 span=20 ended=brake gaps=1/"))
    let again = measure.coastEnded(.cut, at: landed + .milliseconds(30))
    #expect(again == nil)
  }

  @Test("two fingers' scroll says how far its first step went")
  func firstScrollLine() {
    let measure = PadMeasure()
    #expect(measure.scrolled(first: 12.34) == "run=trackpad side=scroll first=12.3")
  }
}
