import Foundation
import Testing

@testable import EchoMac

struct OtherCopiesTests {
  @Test("only another process that is Echo is a copy an update waits for or stops: never this one, never another app")
  func onlyAnotherEcho() {
    let own = getpid()
    #expect(OtherCopies.isOne(pid: own + 1, bundleID: Configuration.bundleID, besides: own))
    #expect(!OtherCopies.isOne(pid: own, bundleID: Configuration.bundleID, besides: own))
    #expect(!OtherCopies.isOne(pid: own + 1, bundleID: "com.apple.finder", besides: own))
    #expect(!OtherCopies.isOne(pid: own + 1, bundleID: nil, besides: own))
  }

  @Test("of copies opened together only the first to start stays, as each of the others gives way to it")
  func onlyTheFirstStays() {
    let started: [pid_t: UInt64] = [30: 5, 10: 7, 20: 7]
    #expect(OtherCopies.first(of: started, besides: 30, openedBy: nil) == nil)
    #expect(OtherCopies.first(of: started, besides: 10, openedBy: nil) == 30)
    #expect(OtherCopies.first(of: started, besides: 20, openedBy: nil) == 30)
    #expect(OtherCopies.first(of: [10: 7, 20: 7], besides: 10, openedBy: nil) == nil)
    #expect(OtherCopies.first(of: [10: 7, 20: 7], besides: 20, openedBy: nil) == 10)
  }

  @Test("a copy opened in another's place, as Quit & Reopen opens one, doesn't give way to that one, only to a third")
  func openedInPlace() {
    let opener = Configuration.value(after: Configuration.reopenArgument, in: ["Echo"] + Reopen.inThisPlace)
      .flatMap { pid_t($0) }
    #expect(opener == getpid())
    #expect(OtherCopies.first(of: [getpid(): 1, 20: 2], besides: 20, openedBy: opener) == nil)
    #expect(OtherCopies.first(of: [30: 0, getpid(): 1, 20: 2], besides: 20, openedBy: opener) == 30)
    #expect(!OtherCopies.another(in: [getpid(): 1, 20: 2], besides: 20, openedBy: opener))
    #expect(OtherCopies.another(in: [getpid(): 1, 20: 2, 30: 3], besides: 20, openedBy: opener))
  }
}
