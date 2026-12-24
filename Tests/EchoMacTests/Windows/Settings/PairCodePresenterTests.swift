import EchoLink
import EchoTestSupport
import Foundation
import SwiftUI
import Testing

@testable import EchoMac
@testable import EchoUI

@MainActor
struct PairCodePresenterTests {
  private let english = Locale(identifier: "en_US")
  private let code = QRModules(side: 1, dark: [true])
  private let scan = PairingRequest(scanned: "Maya’s iPhone", device: .iPhone)

  private func state(
    _ session: PairCodeSession?,
    sharing: Bool = true,
    problem: Problem? = nil,
    reopening: String? = nil,
    request: PairingRequest? = nil,
    choice: PromptChoice = PromptChoice(),
    left: Duration = .seconds(52)
  ) -> PairCodeState? {
    SettingsPresenter.pairCode(
      session,
      sharing: sharing,
      problem: problem,
      reopening: reopening,
      request: request,
      choice: choice,
      left: left,
      locale: english
    )
  }

  private func showing() -> PairCodeSession {
    PairCodeSession(leftOut: true, code: code, shown: 1)
  }

  @Test("the code shows only once the sheet is left out of the picture; until then the tile waits with no code")
  func onlyLeftOut() throws {
    let code = try #require(code)
    #expect(state(showing())?.tile == .code(code))
    #expect(state(showing())?.line == PairCodeWords.scan)
    #expect(state(showing())?.action == nil)
    #expect(state(PairCodeSession(leftOut: false, code: code))?.tile == .preparing)
    #expect(state(PairCodeSession())?.tile == .preparing)
    #expect(state(PairCodeSession())?.line == PairCodeWords.preparing)
    #expect(state(nil) == nil)
  }

  @Test("a code with no route into the tailnet says Tailscale is off on this Mac")
  func noRoute() {
    var session = showing()
    #expect(state(session)?.note == nil)
    session.hasRoute = false
    #expect(state(session)?.note == PairCodeWords.tailscaleOff)
  }

  @Test("a scan's request turns the sheet into the question about that device, as answered so far, and no code")
  func allow() {
    let choice = PromptChoice(control: false, hear: true)
    let asking = state(showing(), request: scan, choice: choice)
    #expect(asking?.request == ApprovalPresenter.scanned(scan, choice: choice, left: .seconds(52), locale: english))
    #expect(asking?.tile == .empty)
    #expect(state(showing(), request: scan, left: .seconds(9))?.request?.urgent == true)
  }

  @Test("a request with a code to compare is the prompt's: the sheet goes on showing its code")
  func codeRequestIsThePrompts() throws {
    let compared = PairingRequest(name: "work", code: SampleCode.code, device: .mac)
    #expect(state(showing(), request: compared)?.request == nil)
    #expect(state(showing(), request: compared)?.tile == .code(try #require(code)))
  }

  @Test("a sheet that stopped, or whose Mac isn't shared, shows no code and the one step that brings one back")
  func noCode() {
    var stopped = showing()
    stopped.code = nil
    stopped.stopped = true
    #expect(state(stopped)?.tile == .empty)
    #expect(state(stopped)?.line == PairCodeWords.stopped)
    #expect(state(stopped)?.action == RowAction(title: PairCodeWords.showNew, event: .showPairCode))
    let off = state(showing(), sharing: false)
    #expect(off?.tile == .empty)
    #expect(off?.line == PairCodeWords.sharingOff)
    #expect(off?.action == RowAction(title: PairCodeWords.turnOn, event: .share(true)))
  }

  @Test(
    "a sheet that couldn't be left out of the picture, or a Mac with nowhere to be dialled, says why and tries again"
  )
  func trouble() {
    var session = showing()
    for (trouble, line) in [
      (PairCodeSession.Trouble.inPicture, PairCodeWords.inPicture), (.nowhere, PairCodeWords.nowhere),
    ] {
      session.trouble = trouble
      #expect(state(session)?.tile == .empty)
      #expect(state(session)?.line == line)
      #expect(state(session)?.action == RowAction(title: SettingsWords.tryAgain, event: .showPairCode))
    }
  }

  @Test("a step that brings a code back leaves Close where it is, so a second click on it never closes the sheet")
  func closeStays() throws {
    let height = { (state: PairCodeState?) in
      NSHostingController(rootView: PairCodeSheet(state: try #require(state)) { _ in })
        .sizeThatFits(in: CGSize(width: CGFloat.infinity, height: .infinity))
        .height
    }
    var stopped = showing()
    stopped.stopped = true
    var inPicture = showing()
    inPicture.trouble = .inPicture
    var nowhere = showing()
    nowhere.trouble = .nowhere
    let waiting = try height(state(PairCodeSession()))
    #expect(try height(state(showing())) == waiting)
    #expect(try height(state(stopped)) == waiting)
    #expect(try height(state(inPicture)) == waiting)
    #expect(try height(state(nowhere)) == waiting)
    #expect(try height(state(showing(), sharing: false)) == waiting)
    #expect(try height(state(showing(), sharing: false, problem: .link(.cantListen))) == waiting)
  }

  @Test(
    "sharing that couldn't start tries again, a Mac too full to share reopens, and no other problem is said here"
  )
  func cantShare() {
    let cantListen = state(showing(), sharing: false, problem: .link(.cantListen))
    #expect(cantListen?.line == SettingsWords.sharingCouldntStart)
    #expect(cantListen?.action == RowAction(title: SettingsWords.tryAgain, event: .share(true)))
    let unsaved = state(showing(), sharing: false, problem: .link(.pairedMacsUnsaved))
    #expect(unsaved?.line == PairCodeWords.sharingOff)
    var full = showing()
    full.trouble = .full
    for shown in [state(full), state(showing(), sharing: false, problem: .link(.overfull))] {
      #expect(shown?.line == LinkError.overfull.description)
      #expect(shown?.action == RowAction(title: SettingsWords.reopen, event: .reopen))
    }
  }

  @Test("while Echo is about to open again the sheet says so, with nothing to press, whatever else is wrong")
  func reopening() {
    for shown in [
      state(showing(), reopening: SettingsWords.reopening),
      state(showing(), sharing: false, problem: .link(.overfull), reopening: SettingsWords.reopening),
    ] {
      #expect(shown?.tile == .preparing)
      #expect(shown?.line == SettingsWords.reopening)
      #expect(shown?.action == nil)
    }
  }

  // Settings, made whole, with the sheet as `session` keeps it.
  private func settings(
    _ session: PairCodeSession?,
    request: PairingRequest? = nil,
    left: Duration = .zero
  ) -> SettingsState {
    SettingsPresenter.state(
      session: SettingsSession(),
      facts: SettingsFacts(
        sharing: true,
        name: "Home",
        macs: [],
        preferences: PreferenceValues.standard,
        permissions: [:],
        openAtLogin: false,
        version: ("1.0", "1"),
        updates: false,
        macOS: OperatingSystemVersion(majorVersion: 26, minorVersion: 0, patchVersion: 0),
        pairCode: session,
        request: request,
        left: left
      )
    )
  }

  @Test("Settings draws the sheet that shows the code while it is up and as it goes away")
  func inSettings() {
    #expect(settings(nil).pairCode == nil)
    #expect(!settings(nil).showsPairCode)
    #expect(settings(showing()).showsPairCode)
    var going = showing()
    going.isShown = false
    #expect(!settings(going).showsPairCode)
    #expect(settings(going).pairCode != nil)
  }

  @Test("the countdown's time written into Settings as drawn is Settings made whole, at every second to the end")
  func countedIsWhole() {
    var asking = showing()
    asking.code = nil
    asking.asking = scan.id
    var drawn = settings(asking, request: scan, left: .seconds(60))
    for left in [Duration.seconds(52), .milliseconds(10_400), .milliseconds(9_600), .zero, .seconds(-2)] {
      drawn = SettingsPresenter.counted(drawn, left: left)
      #expect(drawn == settings(asking, request: scan, left: left))
    }
    #expect(drawn.pairCode?.request?.urgent == true)
  }

  @Test("with no device waiting on the sheet, or no sheet, the countdown changes nothing")
  func countedWithoutRequest() {
    let shown = settings(showing())
    #expect(SettingsPresenter.counted(shown, left: .seconds(3)) == shown)
    let none = settings(nil)
    #expect(SettingsPresenter.counted(none, left: .seconds(3)) == none)
  }
}
