import EchoLink
import EchoTestSupport
import Testing

@testable import EchoApp
@testable import EchoHost

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct PairCodeControllerTests {
  @Test("no code is asked for or drawn before the picture this Mac shares has left the sheet's window out")
  func nothingBeforeLeftOut() async throws {
    let bench = try PairCodeBench()
    bench.startPicture()
    await bench.show()
    await bench.windowWaitedOn()
    #expect(bench.invites == 0)
    #expect(bench.controller.session?.code == nil)
    #expect(bench.controller.session?.leftOut == false)
    #expect(bench.hidden.numbers == [UInt32(PairCodeBench.sheet)])
    try bench.pictureLeavesOut([PairCodeBench.sheet])
    let shown = await bench.code()
    #expect(shown?.leftOut == true)
    #expect(bench.invites == 1)
    #expect(bench.concealed == 1)
  }

  @Test("a sheet the picture couldn't leave out in time shows no code and says so, until its own button asks again")
  func neverLeftOut() async throws {
    let bench = try PairCodeBench()
    bench.startPicture()
    await bench.show()
    await bench.windowWaitedOn()
    await bench.limits.asked(for: HiddenWindows.longestWait)
    bench.limits.end(HiddenWindows.longestWait)
    let failed = await bench.drawn { $0?.trouble != nil }
    #expect(failed?.trouble == .inPicture)
    #expect(failed?.code == nil)
    #expect(bench.invites == 0)
    bench.controller.handle(.showPairCode)
    await bench.windowWaitedOn()
    #expect(bench.invites == 0)
    try bench.pictureLeavesOut([PairCodeBench.sheet])
    await bench.code()
    #expect(bench.invites == 1)
  }

  @Test("a sheet whose window never comes shows no code and says so")
  func sheetNeverCame() async throws {
    let bench = try PairCodeBench()
    bench.controller.show()
    for _ in 0..<PairCodeController.looks {
      await bench.pauses.asked(for: PairCodeController.lookEvery)
      bench.pauses.end(PairCodeController.lookEvery)
    }
    let failed = await bench.drawn { $0?.trouble != nil }
    #expect(failed?.trouble == .inPicture)
    #expect(bench.invites == 0)
    #expect(bench.hidden.numbers.isEmpty)
  }

  @Test("a code is up for half a minute on the clock, then a new one takes its place, and the tenth is the last")
  func expires() async throws {
    let bench = try PairCodeBench()
    await bench.show()
    var showing = await bench.code()
    for count in 1..<PairCodeRule.most {
      #expect(showing?.shown == count)
      await bench.pauses.asked(for: PairCodeRule.every)
      bench.pauses.end(PairCodeRule.every)
      let next = await bench.code(after: showing)
      #expect(next?.code != showing?.code)
      showing = next
    }
    await bench.pauses.asked(for: PairCodeRule.every)
    bench.pauses.end(PairCodeRule.every)
    let stopped = await bench.drawn { $0?.stopped == true }
    #expect(stopped?.code == nil)
    #expect(bench.invites == PairCodeRule.most)
  }

  @Test("a sheet that is no longer the one left out draws no new code")
  func anotherSheet() async throws {
    let bench = try PairCodeBench()
    await bench.show()
    await bench.code()
    await bench.pauses.asked(for: PairCodeRule.every)
    bench.attached = PairCodeBench.sheet + 1
    bench.pauses.end(PairCodeRule.every)
    let failed = await bench.drawn { $0?.trouble != nil }
    #expect(failed?.trouble == .inPicture)
    #expect(failed?.code == nil)
    #expect(failed?.leftOut == false)
    #expect(bench.invites == 1)
  }

  @Test("this Mac with nowhere to dial shows no code and says so")
  func nowhere() async throws {
    let bench = try PairCodeBench()
    bench.hasInvite = false
    await bench.show()
    let failed = await bench.drawn { $0?.trouble != nil }
    #expect(failed?.trouble == .nowhere)
  }

  @Test("closing ends every invite and the code at once, and the window is back in the picture once the sheet ended")
  func close() async throws {
    let bench = try PairCodeBench()
    await bench.show()
    await bench.code()
    bench.controller.close()
    #expect(bench.endings == 1)
    #expect(bench.controller.session?.isShown == false)
    #expect(bench.controller.session?.code == nil)
    #expect(bench.pauses.holding(PairCodeRule.every) == 0)
    #expect(bench.hidden.numbers == [UInt32(PairCodeBench.sheet)])
    bench.sheetEnded()
    #expect(bench.hidden.numbers.isEmpty)
    #expect(bench.controller.session == nil)
  }

  @Test("a sheet whose end macOS never told is back in the picture two seconds after it closed")
  func endNeverTold() async throws {
    let bench = try PairCodeBench()
    await bench.show()
    await bench.code()
    bench.controller.close()
    await bench.pauses.asked(for: PairCodeController.goneWithin)
    #expect(bench.hidden.numbers == [UInt32(PairCodeBench.sheet)])
    bench.pauses.end(PairCodeController.goneWithin)
    await bench.drawn { $0 == nil }
    #expect(bench.hidden.numbers.isEmpty)
  }

  @Test("asked for while the last sheet still goes away, the sheet comes up only once that one has gone")
  func askedWhileGoing() async throws {
    let bench = try PairCodeBench()
    await bench.show()
    await bench.code()
    bench.controller.close()
    bench.controller.show()
    #expect(bench.controller.session?.isShown == false)
    bench.sheetEnded()
    #expect(bench.controller.session?.isShown == true)
    #expect(bench.controller.session?.window == nil)
    await bench.pauses.asked(for: PairCodeController.lookEvery)
    bench.attached = PairCodeBench.sheet + 1
    bench.pauses.end(PairCodeController.lookEvery)
    await bench.code()
    #expect(bench.hidden.numbers == [UInt32(PairCodeBench.sheet + 1)])
  }

  @Test("the person leaving this Mac closes the sheet and ends every invite")
  func away() async throws {
    let bench = try PairCodeBench()
    await bench.show()
    await bench.code()
    bench.sharing.isAway = true
    let closed = await bench.drawn { $0?.isShown == false }
    #expect(closed?.code == nil)
    #expect(bench.endings == 1)
  }

  @Test("sharing switched off takes the code away, and a new one shows once it is on again")
  func sharingOff() async throws {
    let bench = try PairCodeBench()
    await bench.show()
    let first = await bench.code()
    bench.sharing.isOn = false
    await bench.drawn { $0?.code == nil }
    #expect(bench.pauses.holding(PairCodeRule.every) == 0)
    bench.sharing.isOn = true
    await bench.code(after: first)
    #expect(bench.invites == 2)
  }

  @Test("a device that scanned takes the code away while it waits, is said aloud, and its countdown draws each second")
  func scanned() async throws {
    let bench = try PairCodeBench()
    await bench.show()
    let first = await bench.code()
    bench.sharing.asking = PairingRequest(scanned: "Maya’s iPhone")
    let asking = await bench.drawn { $0?.asking != nil }
    #expect(asking?.code == nil)
    #expect(bench.announced == [PairCodeWords.allow("Maya’s iPhone")])
    await bench.pauses.asked(for: PairCodeController.tick)
    bench.pauses.end(PairCodeController.tick)
    await bench.drawn { $0?.asking != nil }
    await bench.pauses.asked(for: PairCodeController.tick)
    bench.sharing.asking = nil
    await bench.code(after: first)
    #expect(bench.pauses.holding(PairCodeController.tick) == 0)
    #expect(bench.invites == 2)
  }

  @Test("Settings closing takes the sheet with it, and one asked for meanwhile doesn't come back")
  func windowClosed() async throws {
    let bench = try PairCodeBench()
    await bench.show()
    await bench.code()
    bench.controller.close()
    bench.controller.show()
    bench.controller.windowClosed()
    bench.sheetEnded()
    #expect(bench.controller.session == nil)
    #expect(bench.hidden.numbers.isEmpty)
  }
}
