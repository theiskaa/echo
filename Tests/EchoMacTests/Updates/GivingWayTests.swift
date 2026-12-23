import Foundation
import Testing

@testable import EchoMac

struct GivingWayTests {
  @Test("a launch gives way in turn to each copy that started before it, as the one it waited for may have ended")
  func eachInTurn() {
    var way = GivingWay()
    #expect(way.look(GivingWay.Earlier(pid: 1, unfinished: nil)) { _ in false } == .wait)
    #expect(way.look(GivingWay.Earlier(pid: 2, unfinished: nil)) { _ in false } == .wait)
    #expect(way.look(GivingWay.Earlier(pid: 2, unfinished: nil)) { _ in false } == .quit)
  }

  @Test("beside a copy with an unfinished update, a launch quits once it handed over, and starts if it ends without")
  func besideAnUpdate() {
    let app = URL(filePath: "/Applications/Echo.app")
    for (staysUnfinished, step) in [(false, GivingWay.Step.quit), (true, .start)] {
      var way = GivingWay()
      #expect(way.look(GivingWay.Earlier(pid: 1, unfinished: app)) { _ in true } == .wait)
      #expect(way.look(nil) { $0 == app && staysUnfinished } == step)
    }
  }
}
