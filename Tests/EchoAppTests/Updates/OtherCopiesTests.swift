import Foundation
import Testing

@testable import EchoApp

struct OtherCopiesTests {
  @Test("only another process that is Echo is a copy an update waits for or stops: never this one, never another app")
  func onlyAnotherEcho() {
    let own = getpid()
    #expect(OtherCopies.isOne(pid: own + 1, bundleID: Configuration.bundleID, besides: own))
    #expect(!OtherCopies.isOne(pid: own, bundleID: Configuration.bundleID, besides: own))
    #expect(!OtherCopies.isOne(pid: own + 1, bundleID: "com.apple.finder", besides: own))
    #expect(!OtherCopies.isOne(pid: own + 1, bundleID: nil, besides: own))
  }
}
