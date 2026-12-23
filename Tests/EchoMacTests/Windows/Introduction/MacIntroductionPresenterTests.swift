import EchoHost
import EchoLink
import EchoTestSupport
import EchoUI
import Foundation
import Testing

@testable import EchoFront
@testable import EchoMac

@MainActor
struct MacIntroductionPresenterTests {
  private enum Unexpected: Error {
    case body
  }

  private let attic = PairedMac(name: "Attic", address: nil, key: .sample("attic"), mayConnectHere: true)
  private let work = PairedMac(name: "Work", address: "work.local", key: .sample("work"), mayConnectHere: false)
  private let phone = PairedMac(
    name: "Maya’s iPhone",
    address: nil,
    key: .sample("phone"),
    mayConnectHere: true,
    device: .iPhone
  )

  // The page, on a Mac whose sharing runs as the person chose, unless changed.
  private func state(
    _ step: IntroductionStep,
    shares: Bool = true,
    _ change: (inout MacIntroductionFacts, inout MainFacts) -> Void = { _, _ in }
  ) -> MacIntroductionState {
    var facts = MacIntroductionFacts.fresh(at: step, shares: shares)
    var window = MainFacts(
      panel: PanelPresenter.state(
        PanelFacts(sharing: shares, host: HostState(), macs: [], connection: .idle, now: .now)
      ),
      macs: [],
      macsKnown: true,
      pages: PageFacts(here: .mac),
      name: "MacBook Pro",
      icon: .laptop,
      looks: MacLooks(),
      canLook: true,
      looking: false,
      permissions: [:],
      asked: [],
      reopening: false,
      pictureBlocked: false
    )
    change(&facts, &window)
    window.macs = facts.directory.listed
    return MacIntroductionPresenter.state(facts, in: window)
  }

  private func permissions(
    _ state: MacIntroductionState
  ) throws -> (rows: [PermissionRowState], next: String?) {
    guard case .permissions(let rows, let next) = state.body else {
      throw Unexpected.body
    }
    return (rows, next)
  }

  private func devices(_ state: MacIntroductionState) throws -> MacDevicesState {
    guard case .devices(let devices) = state.body else {
      throw Unexpected.body
    }
    return devices
  }

  private func shares(_ state: MacIntroductionState) throws -> (shares: Bool, isEnabled: Bool) {
    guard case .uses(let shares, let isEnabled, _, _) = state.body else {
      throw Unexpected.body
    }
    return (shares, isEnabled)
  }

  // The Macs named, found on this network and sharing.
  private func found(_ names: String..., paired: [PairedMac] = []) -> MacDirectory {
    let macs = names.map { FoundMac(name: $0, address: "\($0.lowercased()).local", online: true) }
    var directory = MacDirectory(paired: paired, onNetwork: macs)
    for mac in macs {
      directory.answered(mac.address, with: .sample(mac.name.lowercased()))
    }
    return directory
  }

  private func visit(_ phase: VisitPhase, connectingShown: Bool = true) -> VisitShown {
    var chrome = VisitShown.officeChrome(phase)
    if !connectingShown {
      chrome.message = nil
    }
    return VisitShown(
      address: "studio.local",
      choiceID: "studio.local",
      serial: 1,
      chrome: chrome,
      letIn: false,
      ended: false,
      pairing: connectingShown,
      onStage: false,
      pulse: 0
    )
  }

  @Test("the welcome and pairing are no step; a shared Mac's are of three, and one's that only sees others of two")
  func steps() {
    let presenter = MacIntroductionPresenter.self
    let marks = { (shares: Bool) in
      IntroductionProgress.mac.map { step in
        presenter.steps(at: step, shares: shares)
          .map { [$0.present, $0.count] }
      }
    }
    #expect(marks(true) == [nil, [1, 3], [2, 3], [3, 3]])
    #expect(marks(false) == [nil, [1, 2], nil, [2, 2]])
    #expect(state(.add).frame.steps == presenter.steps(at: .add, shares: true))
    let connecting = state(.add) { _, window in window.visit = visit(.connecting) }
    #expect(connecting.frame.steps == nil)
  }

  @Test("the marks on Use go by what is picked there, before Continue takes it")
  func stepsAsPicked() {
    let picked = state(.use) { facts, _ in facts.picked = false }
    #expect(picked.frame.steps?.count == 2)
  }

  @Test("Use shows what the person chose before, else to share this Mac, until they pick")
  func use() throws {
    #expect(try shares(state(.use, shares: false) { facts, _ in facts.hasChosen = false }).shares)
    #expect(try !shares(state(.use, shares: false)).shares)
    #expect(try shares(state(.use, shares: false) { facts, _ in facts.picked = true }).shares)
  }

  @Test("while an update takes over, neither use can be chosen, and Continue comes once it has")
  func handingOver() throws {
    let waiting = state(.use) { _, window in window.panel.canShare = false }
    #expect(try !shares(waiting).isEnabled)
    #expect(waiting.frame.main == nil)
    #expect(waiting.frame.note == UpdateWords.reopening)
    #expect(state(.use).frame.main?.takesReturn == true)
  }

  @Test("a shared Mac asks for Accessibility, then Screen Recording, and one that only sees others for the first alone")
  func neededPermissions() throws {
    let shared = try permissions(state(.allow)).rows
    #expect(shared.map(\.id) == Permission.guideOrder.map(\.rawValue))
    #expect(shared.map(\.detail) == Permission.guideOrder.map { $0.reason(sharing: true) })
    #expect(state(.allow).frame.title == MacIntroductionWords.allowTitle)

    let seeing = state(.allow, shares: false)
    let rows = try permissions(seeing).rows
    #expect(rows.map(\.id) == [Permission.accessibility.rawValue])
    #expect(rows.map(\.detail) == [Permission.accessibility.reason(sharing: false)])
    #expect(seeing.frame.title == MacIntroductionWords.shortcutsTitle)
  }

  @Test("the pages stay a shared Mac's while sharing can't start, and only Show Code rests")
  func sharingCantStart() throws {
    let stopped = { (facts: inout MacIntroductionFacts, window: inout MainFacts) in
      facts.problem = .link(.cantListen)
      window.panel.isSharing = false
    }
    #expect(try permissions(state(.allow, stopped)).rows.count == 2)
    #expect(try devices(state(.add, stopped)).phone?.isEnabled == false)
    #expect(try devices(state(.add)).phone?.isEnabled == true)
    #expect(try devices(state(.add) { _, window in window.panel.canShare = false }).phone?.isEnabled == false)
  }

  @Test("with Accessibility refused, Screen Recording can still be allowed, and Accessibility stays the one to press")
  func refusedAccessibility() throws {
    let refused = try permissions(state(.allow) { _, window in window.asked = [.accessibility] })
    #expect(refused.next == Permission.accessibility.rawValue)
    #expect(refused.rows.map(\.status) == [.allow(SettingsWords.allow), .allow(SettingsWords.allow)])
    #expect(refused.rows.map(\.detail) == [SettingsWords.off, Permission.screenRecording.reason(sharing: true)])
    #expect(refused.rows.map(\.hint) == [SettingsWords.alreadyOn, MacIntroductionWords.closesAndOpens])
  }

  @Test("while Echo reopens, a permission says what it is for, not to turn it on and reopen")
  func reopening() throws {
    let asked = { (reopening: Bool) in
      try permissions(
        state(.allow) { _, window in
          window.asked = [.screenRecording]
          window.reopening = reopening
        }
      )
      .rows.last
    }
    #expect(try asked(false)?.detail == SettingsWords.offReopen)
    #expect(try asked(true)?.detail == Permission.screenRecording.reason(sharing: true))
    #expect(try asked(true)?.hint == nil)
    #expect(try asked(true)?.isWarning == false)
  }

  @Test("Not Now becomes Continue once every permission is on, and Done once a device on the page is paired")
  func notNow() {
    #expect(state(.allow).frame.main == IntroductionPresenter.onward(IntroductionWords.notNow, ready: false))
    let one = state(.allow) { _, window in window.permissions = [.accessibility: true] }
    #expect(one.frame.main?.title == IntroductionWords.notNow)
    let both = state(.allow) { _, window in window.permissions = [.accessibility: true, .screenRecording: true] }
    #expect(both.frame.main == IntroductionPresenter.onward(IntroductionWords.next, ready: true))

    #expect(state(.add).frame.main == IntroductionPresenter.onward(IntroductionWords.notNow, ready: false))
    for device in [phone, attic, work] {
      let paired = state(.add) { facts, _ in facts.directory.paired = [device] }
      #expect(paired.frame.main == IntroductionPresenter.onward(IntroductionWords.done, ready: true))
      #expect(paired.frame.line == MacIntroductionWords.addAnother)
    }
    let seeing = state(.add, shares: false) { facts, _ in facts.directory.paired = [phone] }
    #expect(seeing.frame.main?.title == IntroductionWords.notNow)
  }

  @Test("on the last page a shared Mac asks for devices, and one that only sees others for Macs, with no code to show")
  func macsOrDevices() throws {
    #expect(state(.add).frame.title == MacIntroductionWords.addDevices)
    #expect(try devices(state(.add)).phone != nil)
    let seeing = state(.add, shares: false)
    #expect(seeing.frame.title == MacIntroductionWords.addMacs)
    #expect(seeing.frame.note == IntroductionWords.getEcho)
    #expect(try devices(seeing).phone == nil)
  }

  @Test(
    "sharing that couldn't start stands in the note's place, with its way forward",
    arguments: [IntroductionStep.allow, .add]
  )
  func problem(step: IntroductionStep) {
    #expect(state(step).frame.note != nil)
    #expect(state(step).problem == nil)
    let failed = state(step) { facts, _ in facts.problem = .link(.cantListen) }
    #expect(failed.problem?.action == RowAction(title: SettingsWords.tryAgain, event: .share(true)))
    #expect(failed.frame.note == nil)
  }

  @Test("just reopened, the permissions' note says Echo is back; one that only sees others has a note only while off")
  func permissionsNote() {
    #expect(state(.allow).frame.note == MacIntroductionWords.whileLocked)
    #expect(state(.allow) { facts, _ in facts.isBack = true }.frame.note == MacIntroductionWords.isBack)
    #expect(state(.allow, shares: false).frame.note == MacIntroductionWords.laterInSettings)
    let on = state(.allow, shares: false) { _, window in window.permissions = [.accessibility: true] }
    #expect(on.frame.note == nil)
  }

  @Test("just after Pair that Mac says it connects and every Pair rests, as they do while Echo is closed")
  func connecting() throws {
    let macs = { (change: @escaping (inout MainFacts) -> Void) in
      try devices(
        state(.add) { facts, window in
          facts.directory = found("Studio", "iMac")
          change(&window)
        }
      )
      .macs.map(\.mac)
    }
    let before = try macs { _ in }
    #expect(before.map(\.canPair) == [true, true])
    let opening = try macs { $0.opening = "studio.local" }
    #expect(opening.map(\.detail) == [MacWords.connecting, MacWords.sharing])
    #expect(opening.map(\.canPair) == [false, false])
    let started = try macs { $0.visit = visit(.connecting, connectingShown: false) }
    #expect(started == opening)
    let closed = try macs { $0.reopening = true }
    #expect(closed.map(\.canPair) == [false, false])
  }

  @Test(
    "those to pair with come first, one that may only open this Mac keeps Pair, one paired has a tick, and each is once"
  )
  func order() throws {
    let admitted = PairedMac(name: "Studio", address: nil, key: .sample("studio"), mayConnectHere: true)
    let directory = found("Studio", "iMac", "Work", paired: [work, attic, phone, admitted])
    let macs = try devices(state(.add) { facts, _ in facts.directory = directory }).macs
    #expect(macs.map(\.mac.name) == ["Studio", "iMac", "Attic", "Work"])
    #expect(macs.map(\.end) == [.pair, .pair, .none, .paired])
    let words = MacIntroductionWords.self
    #expect(macs.map(\.mac.detail) == [words.canOpenThisMac, MacWords.sharing, words.canOpenThisMac, words.paired])
    #expect(macs.map(\.mac.canPair) == [true, true, false, false])

    let seeing = try devices(state(.add, shares: false) { facts, _ in facts.directory = directory }).macs
    #expect(seeing.map(\.mac.name) == ["Studio", "iMac", "Work"])
    #expect(seeing.map(\.mac.detail) == [MacWords.sharing, MacWords.sharing, words.paired])
  }

  @Test("the iPhone or iPad paired last is named on its card, by the name chosen for it, and never among the Macs")
  func joined() throws {
    var looks = MacLooks()
    looks.keep(MacLook(name: "Pocket"), for: phone.choiceID)
    let iPad = PairedMac(name: "iPad", address: nil, key: .sample("iPad"), mayConnectHere: true, device: .iPad)
    let page = try devices(
      state(.add) { facts, window in
        facts.directory.paired = [iPad, phone, attic]
        window.looks = looks
      }
    )
    #expect(page.joined == "Pocket")
    #expect(page.macs.map(\.mac.name) == ["Attic"])
    #expect(try devices(state(.add)).joined == nil)
  }

  @Test("Looking for your Macs shows only with no row, and Not here? with Look Again only under one")
  func looking() throws {
    let none = try devices(state(.add))
    #expect(none.empty?.title == MacIntroductionWords.looking)
    #expect(none.isLooking)
    #expect(none.notHere == nil)
    #expect(none.look == nil)
    let some = try devices(state(.add) { facts, _ in facts.directory.paired = [work] })
    #expect(some.empty == nil)
    #expect(!some.isLooking)
    #expect(some.notHere == MacIntroductionWords.notHere)
    #expect(some.look?.press == .lookAgain)
  }

  @Test("Local Network off says so, with a row too, and of this network alone where Tailscale is asked as well")
  func refused() throws {
    let page = { (hasRow: Bool, hasTailscale: Bool) in
      try devices(
        state(.add) { facts, _ in
          facts.directory = hasRow ? found("Studio") : MacDirectory()
          facts.lastLook = .refused
          facts.hasTailscale = hasTailscale
        }
      )
    }
    let alone = try page(false, false)
    #expect(alone.empty?.title == IntroductionWords.cantLook)
    #expect(!alone.isLooking)
    let row = try page(true, false)
    #expect(row.notHere == MacIntroductionWords.cantLookInALine)
    #expect(row.look == nil)
    let tailscale = try page(false, true)
    #expect(tailscale.empty?.title == MacIntroductionWords.cantLookHere)
    #expect(tailscale.isLooking)
    let both = try page(true, true)
    #expect(both.notHere == MacIntroductionWords.cantLookHereInALine)
    #expect(both.look != nil)
  }

  @Test("Tailscale is offered only while it has a step: to get it, or, once a look found no Mac there, to open it")
  func tailscale() throws {
    let offered = { (change: @escaping (inout MacIntroductionFacts) -> Void) in
      try devices(state(.add) { facts, _ in change(&facts) })
    }
    #expect(try offered { $0.hasTailscale = false }.tailscale?.event == .getTailscale)
    #expect(try offered { $0.lastLook = .held }.tailscale?.event == .openTailscale)
    #expect(try offered { $0.lastLook = .held }.elsewhere != nil)
    #expect(try offered { _ in }.tailscale == nil)
    let there = FoundMac(name: "Work", address: "work", online: false)
    let listed = try offered { facts in
      facts.lastLook = .held
      facts.directory.onTailnet = [there]
    }
    #expect(listed.tailscale == nil)
    #expect(listed.elsewhere == nil)
  }

  @Test("a Mac being paired takes the place of any page, with no problem of this Mac's over it")
  func pairing() {
    for step in IntroductionProgress.mac {
      let paired = state(step) { facts, window in
        facts.problem = .link(.cantListen)
        window.visit = visit(.waiting(SampleCode.code, matched: false))
      }
      guard case .pairing(let message) = paired.body else {
        Issue.record("no pairing on \(step)")
        continue
      }
      #expect(message.code != nil)
      #expect(paired.frame.step == step)
      #expect(paired.problem == nil)
    }
  }

  @Test("the code sheet is drawn until it has gone, and says itself up only until it closes")
  func codeSheet() {
    var session = PairCodeSession()
    #expect(state(.add).code == nil)
    #expect(state(.add) { facts, _ in facts.pairCode = session }.showsCode)
    session.close()
    let closing = state(.add) { facts, _ in facts.pairCode = session }
    #expect(closing.code != nil)
    #expect(!closing.showsCode)
  }
}
