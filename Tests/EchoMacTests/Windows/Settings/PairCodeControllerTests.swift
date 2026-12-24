import EchoFront
import EchoFrontTestSupport
import EchoLink
import EchoTestSupport
import EchoUI
import Testing

@testable import EchoHost
@testable import EchoMac

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct PairCodeControllerTests {
  private func showingCode() async throws -> (PairCodeBench, PairCodeSession?) {
    let bench = try PairCodeBench()
    await bench.show()
    return (bench, await bench.code())
  }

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
    for _ in 0..<PairCodeController.leftOutWaits {
      await bench.limits.asked(for: HiddenWindows.longestWait)
      bench.limits.end(HiddenWindows.longestWait)
    }
    let failed = await bench.drawn { $0?.trouble != nil }
    #expect(failed?.trouble == .inPicture)
    #expect(failed?.code == nil)
    #expect(bench.invites == 0)
    bench.controller.ask()
    await bench.windowWaitedOn()
    #expect(bench.invites == 0)
    try bench.pictureLeavesOut([PairCodeBench.sheet])
    await bench.code()
    #expect(bench.invites == 1)
  }

  @Test("a picture slower than one wait to leave the sheet out is waited for again, and the code shows once it has")
  func slowPicture() async throws {
    let bench = try PairCodeBench()
    bench.startPicture()
    await bench.show()
    await bench.windowWaitedOn()
    await bench.limits.asked(for: HiddenWindows.longestWait)
    bench.limits.end(HiddenWindows.longestWait)
    // Waited on again, rather than given up on.
    await bench.limits.asked(for: HiddenWindows.longestWait)
    #expect(bench.controller.session?.trouble == nil)
    try bench.pictureLeavesOut([PairCodeBench.sheet])
    let shown = await bench.code()
    #expect(shown?.trouble == nil)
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

  @Test("each code shows for half a minute on the given clock, then a new one comes, and none after the tenth")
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

  @Test("sharing turned on with the sheet's own button starts a sheet that couldn't show a code over, and opens none")
  func startsOver() async throws {
    let bench = try PairCodeBench()
    bench.controller.startOver()
    #expect(bench.controller.session == nil)
    bench.hasInvite = false
    await bench.show()
    await bench.drawn { $0?.trouble == .nowhere }
    bench.sharing.isOn = false
    bench.hasInvite = true
    bench.sharing.isOn = true
    bench.controller.startOver()
    #expect(await bench.code()?.trouble == nil)
  }

  @Test("a sheet that is no longer the one left out draws no new code")
  func anotherSheet() async throws {
    let (bench, _) = try await showingCode()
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

  @Test("a sheet opened once this Mac keeps too much shows no code and says why, not that the Mac can't be found")
  func fullNoCode() async throws {
    let bench = try PairCodeBench()
    bench.hasInvite = false
    bench.sharing.isFull = true
    await bench.show()
    let failed = await bench.drawn { $0?.trouble != nil }
    #expect(failed?.trouble == .full)
  }

  @Test("a code showing as this Mac fills goes at once, and the sheet says why")
  func fullTakesCodeDown() async throws {
    let (bench, _) = try await showingCode()
    bench.sharing.isFull = true
    let failed = await bench.drawn { $0?.trouble != nil }
    #expect(failed?.trouble == .full)
    #expect(failed?.code == nil)
  }

  @Test("closing ends every invite and the code at once, and the window is back in the picture once the sheet ended")
  func close() async throws {
    let (bench, _) = try await showingCode()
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
    let (bench, _) = try await showingCode()
    bench.controller.close()
    await bench.pauses.asked(for: PairCodeController.goneWithin)
    #expect(bench.hidden.numbers == [UInt32(PairCodeBench.sheet)])
    bench.pauses.end(PairCodeController.goneWithin)
    await bench.drawn { $0 == nil }
    #expect(bench.hidden.numbers.isEmpty)
  }

  @Test("asked for while the last sheet still goes away, the sheet comes up only once that one has gone")
  func askedWhileGoing() async throws {
    let (bench, _) = try await showingCode()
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

  @Test("asked for again while a sheet whose end macOS never told goes away, a Mac that filled meanwhile says so")
  func fullWhileGoing() async throws {
    let (bench, _) = try await showingCode()
    bench.controller.close()
    await bench.pauses.asked(for: PairCodeController.goneWithin)
    bench.controller.show()
    bench.hasInvite = false
    bench.sharing.isFull = true
    // The last sheet has gone, and only the time given to it says so.
    bench.attached = nil
    bench.pauses.end(PairCodeController.goneWithin)
    await bench.pauses.asked(for: PairCodeController.lookEvery)
    bench.attached = PairCodeBench.sheet + 1
    bench.pauses.end(PairCodeController.lookEvery)
    let failed = await bench.drawn { $0?.trouble != nil }
    #expect(failed?.trouble == .full)
  }

  @Test("the person leaving this Mac closes the sheet and ends every invite")
  func away() async throws {
    let (bench, _) = try await showingCode()
    bench.sharing.isAway = true
    let closed = await bench.drawn { $0?.isShown == false }
    #expect(closed?.code == nil)
    #expect(bench.endings == 1)
  }

  @Test("sharing switched off takes the code away, and a new one shows once it is on again")
  func sharingOff() async throws {
    let (bench, first) = try await showingCode()
    bench.sharing.isOn = false
    await bench.drawn { $0?.code == nil }
    #expect(bench.pauses.holding(PairCodeRule.every) == 0)
    bench.sharing.isOn = true
    await bench.code(after: first)
    #expect(bench.invites == 2)
  }

  @Test("echo closing for an update takes the code away, and an update that failed shows a new one as echo opens")
  func closedForUpdate() async throws {
    let (bench, first) = try await showingCode()
    bench.sharing.isClosed = true
    await bench.drawn { $0?.code == nil }
    #expect(bench.pauses.holding(PairCodeRule.every) == 0)
    bench.sharing.isClosed = false
    await bench.code(after: first)
    #expect(bench.invites == 2)
  }

  @Test("the app's sheet reads echo as closed for an update while it is, so no code shows then")
  func liveClosed() throws {
    let echo = EchoController.keyless(Preferences(PreferenceStore.inMemory()))
    let sharing = PairCodeSharing.live(echo, presence: Presence(from: .at(locked: false, onConsole: true)))
    #expect(!sharing.isClosed())
    echo.shutForUpdate(true)
    #expect(sharing.isClosed())
  }

  @Test("the app's sheet waits with a code until sharing listens, as while the last Stop still holds")
  func liveListens() async {
    await EchoController.withSharing { echo, _, _ in
      let sharing = PairCodeSharing.live(echo, presence: Presence(from: .at(locked: false, onConsole: true)))
      #expect(echo.sharing)
      #expect(!sharing.takesCodes)
      var listening = HostState()
      listening.isListening = true
      await echo.heard(listening)
      #expect(sharing.takesCodes)
    }
  }

  @Test("a device that scanned takes the code away while it waits, is said aloud, and its countdown draws each second")
  func scanned() async throws {
    let (bench, first) = try await showingCode()
    bench.sharing.asking = PairingRequest(scanned: "Maya’s iPhone", device: .mac)
    let asking = await bench.drawn { $0?.asking != nil }
    #expect(asking?.code == nil)
    #expect(bench.announced == [ApprovalWords.title("Maya’s iPhone")])
    await bench.pauses.asked(for: PairCodeController.tick)
    bench.pauses.end(PairCodeController.tick)
    await bench.countedDown()
    await bench.pauses.asked(for: PairCodeController.tick)
    bench.sharing.asking = nil
    await bench.code(after: first)
    #expect(bench.pauses.holding(PairCodeController.tick) == 0)
    #expect(bench.invites == 2)
  }

  @Test("each second a device waits only the countdown is drawn again, until the device goes or the sheet closes")
  func countdownOnly() async throws {
    let (bench, _) = try await showingCode()
    bench.sharing.asking = PairingRequest(scanned: "Maya’s iPhone", device: .mac)
    await bench.drawn { $0?.asking != nil }
    let changes = bench.changes
    for _ in 0..<3 {
      await bench.pauses.asked(for: PairCodeController.tick)
      bench.pauses.end(PairCodeController.tick)
      await bench.countedDown()
    }
    #expect(bench.changes == changes)
    #expect(bench.countdowns == 3)
    let replacement = PairingRequest(scanned: "Studio", device: .iPad)
    bench.sharing.asking = replacement
    await bench.drawn { $0?.asking == replacement.id }
    await bench.pauses.asked(for: PairCodeController.tick)
    #expect(bench.pauses.holding(PairCodeController.tick) == 1)
    bench.controller.close()
    #expect(bench.pauses.holding(PairCodeController.tick) == 0)
    await bench.turn()
    #expect(bench.countdowns == 3)
  }

  @Test("a switch in the question changes its own choice for the device asking, and nothing while none asks")
  func choices() throws {
    let bench = try PairCodeBench()
    bench.controller.answer(.letHear(true))
    #expect(bench.chosen.isEmpty)
    bench.sharing.asking = PairingRequest(scanned: "Maya’s iPhone", device: .iPhone)
    bench.controller.answer(.letHear(true))
    bench.controller.answer(.letUnlock(true))
    bench.controller.answer(.letHear(false))
    #expect(bench.chosen == [.letHear(true), .letUnlock(true), .letHear(false)])
  }

  @Test("Settings closing takes the sheet with it, and one asked for meanwhile doesn't come back")
  func windowClosed() async throws {
    let (bench, _) = try await showingCode()
    bench.controller.close()
    bench.controller.show()
    bench.controller.windowClosed()
    bench.sheetEnded()
    #expect(bench.controller.session == nil)
    #expect(bench.hidden.numbers.isEmpty)
  }

  @Test("of two windows' sheets only one is up: each closes the other as it comes up")
  func takesTurns() async throws {
    let settings = try PairCodeBench()
    let introduction = try PairCodeBench()
    introduction.controller.takesTurns(with: settings.controller)
    await settings.show()
    await settings.code()
    introduction.controller.ask()
    #expect(settings.controller.session?.isShown == false)
    #expect(introduction.controller.session?.isShown == true)
    settings.sheetEnded()
    settings.controller.ask()
    #expect(introduction.controller.session?.isShown != true)
    #expect(settings.controller.session?.isShown == true)
  }

  @Test("closed while it looks for the sheet's window, the sheet stops looking, and nothing is left out or drawn")
  func closedWhileLooking() async throws {
    let bench = try PairCodeBench()
    bench.controller.show()
    await bench.pauses.asked(for: PairCodeController.lookEvery)
    bench.controller.close()
    #expect(bench.pauses.holding(PairCodeController.lookEvery) == 0)
    #expect(bench.controller.session == nil)
    bench.attached = PairCodeBench.sheet
    await bench.turn()
    #expect(bench.hidden.numbers.isEmpty)
    #expect(bench.concealed == 0)
    #expect(bench.invites == 0)
  }

  @Test("a look cancelled just as the sheet's window came leaves nothing out and draws nothing")
  func cancelledAsTheSheetCame() async throws {
    let bench = try PairCodeBench()
    bench.controller.show()
    await bench.pauses.asked(for: PairCodeController.lookEvery)
    bench.attached = PairCodeBench.sheet
    bench.pauses.end(PairCodeController.lookEvery)
    bench.attached = nil
    bench.controller.close()
    bench.attached = PairCodeBench.sheet
    await bench.turn()
    #expect(bench.concealed == 0)
    #expect(bench.hidden.numbers.isEmpty)
    #expect(bench.controller.session == nil)
    #expect(bench.invites == 0)
  }

  @Test("closed while the picture is yet to leave the sheet out, the wait ends, no code is asked for, and it is back")
  func closedWhileLeavingOut() async throws {
    let bench = try PairCodeBench()
    bench.startPicture()
    await bench.show()
    await bench.windowWaitedOn()
    await bench.limits.asked(for: HiddenWindows.longestWait)
    bench.controller.close()
    #expect(bench.limits.holding(HiddenWindows.longestWait) == 0)
    try bench.pictureLeavesOut([PairCodeBench.sheet])
    await bench.turn()
    #expect(bench.invites == 0)
    #expect(bench.controller.session?.code == nil)
    #expect(bench.controller.session?.leftOut == false)
    bench.sheetEnded()
    #expect(bench.hidden.numbers.isEmpty)
    #expect(bench.controller.session == nil)
  }

  @Test("closed while an invite is being made, the invite is cancelled and its code never drawn, and the sheet is back")
  func closedWhileInviting() async throws {
    let bench = try PairCodeBench()
    bench.holdsInvites = true
    await bench.show()
    await bench.invitePending()
    bench.controller.close()
    #expect(bench.invitesCancelled == 1)
    bench.releaseInvite()
    await bench.turn()
    #expect(bench.controller.session?.code == nil)
    #expect(bench.controller.session?.shown == 0)
    bench.sheetEnded()
    #expect(bench.hidden.numbers.isEmpty)
    #expect(bench.controller.session == nil)
  }

  @Test("a code still being made as this Mac fills is not shown once it comes, and the sheet says why")
  func fullWhileMaking() async throws {
    let bench = try PairCodeBench()
    bench.asInviteComes = { bench.sharing.isFull = true }
    await bench.show()
    await bench.drawn { $0?.trouble == .full }
    // Not cancelled, its making would wait for good, as nothing here ends the half minute its code shows for.
    try #require(bench.controller.showing?.isCancelled == true)
    await bench.controller.showing?.value
    #expect(bench.controller.session?.code == nil)
    #expect(bench.controller.session?.trouble == .full)
  }

  @Test("a code made while another sheet took the place of the one left out is not drawn in it")
  func anotherSheetWhileMaking() async throws {
    let bench = try PairCodeBench()
    bench.whileMakingCode = { bench.attached = PairCodeBench.sheet + 1 }
    await bench.show()
    let next = await bench.drawn { $0?.code != nil || $0?.trouble != nil }
    #expect(next?.code == nil)
    #expect(next?.trouble == .inPicture)
  }

  @Test("the code showing stays until the next one is made and takes its place, so the sheet never goes empty between")
  func staysWhileMaking() async throws {
    let (bench, first) = try await showingCode()
    var meanwhile: QRModules?
    bench.whileMakingCode = { meanwhile = bench.controller.session?.code }
    await bench.pauses.asked(for: PairCodeRule.every)
    bench.pauses.end(PairCodeRule.every)
    let next = await bench.drawn { _ in true }
    #expect(meanwhile == first?.code)
    #expect(next?.shown == 2)
    #expect(next?.code != nil)
  }
}
