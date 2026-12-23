import EchoFront
import EchoLink
import EchoTestSupport
import EchoUI
import Foundation
import Testing

@testable import EchoMac

@MainActor
struct SetupPresenterTests {
  private let tahoe = OperatingSystemVersion(majorVersion: 26, minorVersion: 2, patchVersion: 0)

  private func state(_ change: (inout SetupFacts) -> Void = { _ in }) -> SetupState {
    var facts = SetupFacts(
      sharing: true,
      name: "This MacBook",
      directory: MacDirectory(),
      looks: MacLooks(),
      tailscaleInstalled: true,
      permissions: [:],
      asked: [],
      macOS: tahoe
    )
    change(&facts)
    return SetupPresenter.state(facts)
  }

  private func row(_ id: String, in state: SetupState) -> SetupRowState? {
    state.devices.first { $0.id == id }
  }

  private func allow(_ permission: Permission) -> RowAction {
    RowAction(title: SettingsWords.allow, event: .allow(permission.rawValue))
  }

  @Test("what is left comes in the guide's order, with one main button, and what is on goes under this Mac")
  func leftFirst() {
    let both = state()
    #expect(both.steps.map(\.id) == Permission.guideOrder.map(\.rawValue))
    #expect(both.steps.map(\.main) == [allow(.accessibility), nil])
    #expect(both.steps.map(\.others) == [[], [allow(.screenRecording)]])
    #expect(both.allowed.isEmpty)
    #expect(both.line == SetupWords.left(2))

    let one = state { $0.permissions = [.accessibility: true] }
    #expect(one.steps.map(\.main) == [allow(.screenRecording)])
    #expect(one.allowed.map(\.id) == [Permission.accessibility.rawValue])
    #expect(one.line == SetupWords.left(1))
    #expect(one.later == SetupWords.later)

    let ready = state { $0.permissions = [.accessibility: true, .screenRecording: true] }
    #expect(ready.isReady)
    #expect(ready.allowed.count == 2)
    #expect(ready.line == SetupWords.left(0))
    #expect(ready.later == nil)
  }

  @Test("a permission is named as System Settings names it on this macOS, Screen Recording without its sound")
  func names() {
    for major in [26, 27] {
      let macOS = OperatingSystemVersion(majorVersion: major, minorVersion: 0, patchVersion: 0)
      let names = [Permission.accessibility.title(on: macOS), SetupWords.screenRecording]
      let left = state { $0.macOS = macOS }
      #expect(left.steps.map(\.title) == names.map(SetupWords.allow))
      let ready = state { facts in
        facts.macOS = macOS
        facts.permissions = [.accessibility: true, .screenRecording: true]
      }
      #expect(ready.allowed.map(\.title) == names.reversed())
    }
  }

  @Test("a Mac that isn't shared needs Accessibility alone, for its shortcuts, not for others to click here")
  func notShared() {
    let left = state { $0.sharing = false }
    #expect(left.steps.map(\.id) == [Permission.accessibility.rawValue])
    #expect(left.steps.map(\.detail) == [SetupWords.shortcutsGo])
    let ready = state { facts in
      facts.sharing = false
      facts.permissions = [.accessibility: true]
    }
    #expect(ready.isReady)
    #expect(ready.allowed.map(\.detail) == [SetupWords.shortcutsGo])
  }

  @Test(
    "once asked for, Screen Recording has Reopen beside Allow…, which stays the main button, and neither while reopening"
  )
  func reopen() {
    let asked = state { facts in
      facts.permissions = [.accessibility: true]
      facts.asked = [.accessibility, .screenRecording]
    }
    let step = asked.steps.first
    #expect(step?.main == allow(.screenRecording))
    #expect(step?.others == [RowAction(title: SettingsWords.reopen, event: .reopen)])
    #expect(step?.detail == SettingsWords.offReopen)

    let reopening = state { facts in
      facts.permissions = [.accessibility: true]
      facts.asked = [.screenRecording]
      facts.reopening = true
    }
    #expect(reopening.steps.first?.progress == SettingsWords.reopening)
    #expect(reopening.steps.first?.main == nil)
    #expect(reopening.steps.first?.others.isEmpty == true)
  }

  @Test("Screen Recording on, yet refused until Echo reopens, is a thing left in the sidebar's words, with Reopen")
  func refusedPicture() {
    let state = { (reopening: Bool) in
      state { facts in
        facts.permissions = [.accessibility: true, .screenRecording: true]
        facts.pictureBlocked = true
        facts.reopening = reopening
      }
    }
    let refused = state(false)
    #expect(refused.steps.map(\.title) == [MainWords.cantBeSeen])
    #expect(refused.steps.map(\.detail) == [MainWords.reopenToFix])
    #expect(refused.steps.map(\.main) == [RowAction(title: SettingsWords.reopen, event: .reopen)])
    #expect(refused.steps.allSatisfy { $0.others.isEmpty })
    #expect(refused.line == SetupWords.left(1))
    #expect(refused.allowed.map(\.id) == [Permission.accessibility.rawValue])
    let reopening = state(true)
    #expect(reopening.steps.map(\.progress) == [SettingsWords.reopening])
  }

  @Test("the Macs found are those the main window lists, a paired one that is asleep too, by the names chosen here")
  func found() {
    var directory = MacDirectory(
      paired: [PairedMac(name: "Attic", address: "attic", key: .sample("attic"), mayConnectHere: false)],
      onTailnet: [FoundMac(name: "work", address: "work", online: true)],
      onNetwork: [
        FoundMac(name: "Studio", address: "studio.local", online: true),
        FoundMac(name: "Printer Mac", address: "printer.local", online: true),
      ]
    )
    directory.answered("work", with: .sample("work"))
    directory.answered("studio.local", with: .sample("studio"))
    directory.answered("printer.local", with: nil)
    var looks = MacLooks()
    looks.keep(MacLook(name: "Work MacBook"), for: "work")
    let state = state { facts in
      facts.directory = directory
      facts.looks = looks
    }
    let macs = row("macs", in: state)
    #expect(macs?.title == SetupWords.found(3))
    #expect(macs?.detail == SetupWords.list(["Attic", "Work MacBook", "Studio"]))
    #expect(macs?.end == .done(nil))
  }

  @Test("with no Mac sharing, Setup says what makes one appear, with nothing to click here")
  func noneFound() {
    let found = MacDirectory(onNetwork: [FoundMac(name: "Studio", address: "studio.local", online: true)])
    let macs = row("macs", in: state { $0.directory = found })
    #expect(macs?.title == SetupWords.noMacs)
    #expect(macs?.detail == SetupWords.noMacsDetail)
    #expect(macs?.end == .nothing)
  }

  @Test("Tailscale has a row only while it has a step: to get it, or, once a look found no Mac there, to open it")
  func tailscale() {
    let get = RowAction(title: SetupWords.getTailscale, event: .getTailscale)
    #expect(row("tailscale", in: state { $0.tailscaleInstalled = false })?.end == .action(get))

    let open = RowAction(title: SetupWords.openTailscale, event: .openTailscale)
    #expect(row("tailscale", in: state())?.end == .action(open))
    #expect(row("tailscale", in: state { $0.hasLooked = false }) == nil)

    let asleep = FoundMac(name: "work", address: "work", online: false)
    #expect(row("tailscale", in: state { $0.directory = MacDirectory(onTailnet: [asleep]) }) == nil)
  }

  @Test("an iPhone or iPad's row shows the code, last, but not while an update hands sharing over")
  func phone() {
    let show = RowAction(title: PairCodeWords.showCode, event: .showPairCode)
    #expect(state().devices.last?.id == "phone")
    #expect(row("phone", in: state())?.end == .action(show))
    #expect(row("phone", in: state { $0.handingOver = true })?.end == .nothing)
  }

  @Test("sharing that couldn't start is a warning row with Try Again, and one more thing left, so Echo isn't ready")
  func shareProblem() {
    #expect(state().shareProblem == nil)
    let cantListen = state { facts in
      facts.sharing = false
      facts.problem = .link(.cantListen)
      facts.permissions = [.accessibility: true]
    }
    #expect(cantListen.shareProblem?.action == RowAction(title: SettingsWords.tryAgain, event: .share(true)))
    #expect(cantListen.steps.isEmpty)
    #expect(cantListen.line == SetupWords.left(1))
    #expect(!cantListen.isReady)
  }

  @Test(
    "a problem that leaves something to do is one more thing left, shared or not",
    arguments: [Problem.link(.cantListen), .reopenFailed]
  )
  func problemLeft(_ problem: Problem) {
    for sharing in [false, true] {
      let reported = state { facts in
        facts.sharing = sharing
        facts.problem = problem
        facts.permissions = [.screenRecording: true, .accessibility: true]
      }
      #expect(reported.line == SetupWords.left(1))
      #expect(!reported.isReady)
    }
  }

  @Test(
    "a problem nothing in Setup can end is said on a Mac that isn't shared, and leaves nothing to do, so Echo is ready",
    arguments: [Problem.pairAgain, .listLost, .choicesUnread]
  )
  func nothingToDo(_ problem: Problem) {
    let said = state { facts in
      facts.sharing = false
      facts.problem = problem
      facts.permissions = [.accessibility: true]
    }
    #expect(said.shareProblem?.text == problem.description)
    #expect(said.line == SetupWords.left(0))
    #expect(said.isReady)
  }

  @Test("without this Mac's key nothing is offered that needs it")
  func noKey() {
    #expect(state { $0.canLook = false }.devices.isEmpty)
  }

  @Test("the switch rests while an update hands sharing over, and says why")
  func handingOver() {
    #expect(state().share.isEnabled)
    #expect(state().share.detail == SetupWords.shareDetail)
    let share = state { $0.handingOver = true }.share
    #expect(!share.isEnabled)
    #expect(share.detail == UpdateWords.reopening)
  }

  @Test("the switch has the icon chosen for this Mac")
  func icon() {
    #expect(state { $0.looks.thisDevice.icon = .macStudio }.share.symbol == MacIcon.macStudio.symbol)
  }
}
