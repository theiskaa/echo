import Testing

@testable import EchoMobile

struct FingerCountTests {
  private func after(_ milliseconds: Int) -> Duration {
    .seconds(51_081) + .milliseconds(milliseconds)
  }

  @Test("a gesture waits while a finger may still join it, and acts once none has for the settle time")
  func settles() {
    var count = FingerCount()
    #expect(count.landed(at: after(0)) == nil)
    #expect(count.standing(of: 1) == .settling)
    count.moved(at: after(49))
    #expect(count.standing(of: 1) == .settling)
    count.moved(at: after(50))
    #expect(count.standing(of: 1) == .acts)
  }

  @Test("a finger landing inside the settle time makes the gesture the larger count's, which settles from its landing")
  func joinsInside() {
    var count = FingerCount()
    _ = count.landed(at: after(0))
    _ = count.landed(at: after(0))
    #expect(count.landed(at: after(17)) == 2)
    count.moved(at: after(60))
    #expect(count.standing(of: 2) == .passed)
    #expect(count.standing(of: 3) == .settling)
    count.moved(at: after(67))
    #expect(count.standing(of: 3) == .acts)
  }

  @Test("a finger landing long after takes over from the fewer, which act no more")
  func takesOverLate() {
    var count = FingerCount()
    _ = count.landed(at: after(0))
    count.moved(at: after(200))
    #expect(count.standing(of: 1) == .acts)
    #expect(count.landed(at: after(200)) == 1)
    #expect(count.standing(of: 1) == .passed)
    #expect(count.standing(of: 2) == .settling)
  }

  @Test("fewer fingers never take the gesture back until every finger has lifted")
  func neverBack() {
    var count = FingerCount()
    for _ in 1...3 {
      _ = count.landed(at: after(0))
    }
    count.lifted(at: after(300))
    count.moved(at: after(400))
    #expect(count.standing(of: 2) == .passed)
    #expect(count.standing(of: 3) == .acts)
    #expect(count.landed(at: after(450)) == nil)
    #expect(count.standing(of: 3) == .acts)
    count.lifted(at: after(500))
    count.lifted(at: after(500))
    #expect(count.standing(of: 1) == .passed)
  }

  @Test("fingers that have all lifted are settled, as a tap's are when it is read, and the next touch counts afresh")
  func liftedIsSettled() {
    var count = FingerCount()
    _ = count.landed(at: after(0))
    _ = count.landed(at: after(20))
    count.lifted(at: after(40))
    count.lifted(at: after(45))
    #expect(count.standing(of: 2) == .acts)
    #expect(count.standing(of: 1) == .passed)
    #expect(count.landed(at: after(300)) == nil)
    #expect(count.standing(of: 1) == .settling)
    #expect(count.standing(of: 2) == .passed)
  }
}
