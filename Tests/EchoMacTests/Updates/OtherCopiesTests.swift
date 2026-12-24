import Foundation
import Testing

@testable import EchoMac

struct OtherCopiesTests {
  @Test("only another process that is Echo is a copy an update waits for or stops: never this one, never another app")
  func onlyAnotherEcho() {
    let (own, echo) = (getpid(), Configuration.bundleID)
    let file = URL(filePath: "/Applications/Echo.app/Contents/MacOS/Echo")
    #expect(OtherCopies.isOne(pid: own + 1, bundleID: echo, executable: file, besides: own))
    #expect(OtherCopies.isOne(pid: own + 1, bundleID: echo, executable: nil, besides: own))
    #expect(!OtherCopies.isOne(pid: own, bundleID: echo, executable: file, besides: own))
    #expect(!OtherCopies.isOne(pid: own + 1, bundleID: "com.apple.finder", executable: file, besides: own))
    #expect(!OtherCopies.isOne(pid: own + 1, bundleID: nil, executable: file, besides: own))
  }

  @Test("the iPad's Echo open on this Mac is no copy of the Mac's, which would otherwise quit beside it")
  func besideTheIPads() {
    let file = URL(filePath: "/Applications/Echo.app/Wrapper/Echo.app/Echo")
    #expect(!OtherCopies.isOne(pid: 2, bundleID: Configuration.bundleID, executable: file, besides: 1))
  }

  @Test("an answer from macOS that leaves out the copy that asks is not taken for the copies that run")
  func answerWithoutThisCopy() {
    #expect(OtherCopies.canBeAll([10, 20], own: 10))
    #expect(!OtherCopies.canBeAll([], own: 10))
    #expect(!OtherCopies.canBeAll([20], own: 10))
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
