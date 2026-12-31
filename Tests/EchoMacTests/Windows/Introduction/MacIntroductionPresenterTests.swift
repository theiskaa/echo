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

  private func permissions(_ state: MacIntroductionState) throws -> [MacPermissionState] {
    guard case .permissions(let permissions) = state.body else {
      throw Unexpected.body
    }
    return permissions
  }

  // The page of permissions with some on, some asked for on it one after another, some asked for at any time, and the
  // picture refused or not.
  private func allowing(
    on: Set<Permission> = [],
    asked: [Permission] = [],
    ever: Set<Permission> = [],
    shares: Bool = true,
    pictureBlocked: Bool = false,
    reopening: Bool = false,
    problem: Problem? = nil
  ) -> MacIntroductionState {
    state(.allow, shares: shares) { facts, window in
      facts.problem = problem
      for permission in asked {
        facts.asked.follow(on: .allow, guided: permission, allowed: [])
      }
      window.permissions = Dictionary(uniqueKeysWithValues: on.map { ($0, true) })
      window.asked = ever.union(asked)
      window.pictureBlocked = pictureBlocked
      window.reopening = reopening
    }
  }

  private func allow(_ permission: Permission) -> MainEvent {
    .introduction(.settings(.allow(permission.rawValue)))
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

  @Test("the welcome and pairing are no step, and every other page is one of three, whatever the Mac is for")
  func steps() {
    for shares in [true, false] {
      let marks = IntroductionProgress.mac.map { step in
        state(step, shares: shares).frame.steps
          .map { [$0.present, $0.count] }
      }
      #expect(marks == [nil, [1, 3], [2, 3], [3, 3]])
    }
    let connecting = state(.add) { _, window in window.visit = visit(.connecting) }
    #expect(connecting.frame.steps == nil)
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
    let shared = allowing()
    let two = try permissions(shared)
    #expect(two.map(\.id) == Permission.guideOrder.map(\.rawValue))
    #expect(two.first?.detail == Permission.accessibility.reason(sharing: true))
    #expect(shared.frame.title == MacIntroductionWords.allowTitle)

    let seeing = allowing(shares: false)
    let one = try permissions(seeing)
    #expect(one.map(\.id) == [Permission.accessibility.rawValue])
    #expect(one.first?.detail == Permission.accessibility.reason(sharing: false))
    #expect(seeing.frame.title == MacIntroductionWords.shortcutsTitle)
  }

  @Test("a code can be asked for while sharing waits for the last page's first look")
  func codeBeforeSharing() throws {
    let waiting = state(.add) { facts, window in (facts.sharingWaits, window.panel.isSharing) = (true, false) }
    #expect(try devices(waiting).phone?.isEnabled == true)
  }

  @Test("the pages stay a shared Mac's while sharing can't start, and only Show Code rests")
  func sharingCantStart() throws {
    let stopped = { (facts: inout MacIntroductionFacts, window: inout MainFacts) in
      facts.problem = .link(.cantListen)
      window.panel.isSharing = false
    }
    #expect(try permissions(state(.allow, stopped)).count == 2)
    #expect(try devices(state(.add, stopped)).phone?.isEnabled == false)
    #expect(try devices(state(.add)).phone?.isEnabled == true)
    #expect(try devices(state(.add) { _, window in window.panel.canShare = false }).phone?.isEnabled == false)
  }

  @Test("the main button asks for the first permission still off, never by Return, and is Continue once none is")
  func mainButtonAllows() {
    let none = allowing().frame.main
    #expect(none?.event == allow(.accessibility))
    #expect(none?.isProminent == true)
    #expect(none?.takesReturn == false)
    #expect(allowing(on: [.accessibility]).frame.main?.event == allow(.screenRecording))
    #expect(allowing(on: [.screenRecording]).frame.main?.event == allow(.accessibility))
    let onward = IntroductionPresenter.onward(IntroductionWords.next, ready: true)
    #expect(allowing(on: [.accessibility, .screenRecording]).frame.main == onward)
    #expect(allowing(on: [.accessibility], shares: false).frame.main == onward)
  }

  @Test("before macOS 27 the button asks for Accessibility by that name, and from it by Device Control's")
  func namesAccessibility() {
    let asks = { (macOS: Int) in
      let version = OperatingSystemVersion(majorVersion: macOS, minorVersion: 0, patchVersion: 0)
      return state(.allow) { facts, _ in facts.macOS = version }.frame.main?.title
    }
    #expect(asks(26) == MacIntroductionWords.allowAccessibility)
    #expect(asks(27) == MacIntroductionWords.allowDeviceControl)
  }

  @Test("one permission is the one to do, waiting for macOS once asked for, and those after it are next")
  func standings() throws {
    let words = MacIntroductionWords.self
    let none = try permissions(allowing())
    #expect(none.map(\.standing) == [.present, .next(words.nextUp)])
    let before = try permissions(allowing(ever: [.accessibility]))
    #expect(before.map(\.standing) == [.present, .next(words.nextUp)])
    let asked = try permissions(allowing(asked: [.accessibility]))
    #expect(asked.map(\.standing) == [.asked, .next(words.nextUp)])
    #expect(asked.map(\.detail) == [words.waiting, words.othersSee])
    let first = try permissions(allowing(on: [.accessibility]))
    #expect(first.map(\.standing) == [.on(words.allowed), .present])
    let last = try permissions(allowing(on: [.screenRecording]))
    #expect(last.map(\.standing) == [.present, .on(words.allowed)])
    #expect(last.last?.detail == words.othersSeeNow)
  }

  @Test("a permission asked for before its turn is the one to do, and the one passed over is off with no word")
  func outOfTurn() throws {
    let words = MacIntroductionWords.self
    let second = allowing(asked: [.screenRecording])
    let passed = try permissions(second)
    #expect(passed.map(\.standing) == [.passed, .asked])
    #expect(passed.last?.detail == MainWords.turnOnThenReopen)
    #expect(second.frame.main?.event == .introduction(.settings(.reopen)))
    let back = allowing(asked: [.screenRecording, .accessibility])
    let both = try permissions(back)
    #expect(both.map(\.standing) == [.asked, .next(words.nextUp)])
    #expect(both.map(\.detail) == [words.waiting, MainWords.turnOnThenReopen])
    #expect(back.frame.main?.event == allow(.accessibility))
  }

  @Test("each permission still off is asked for by its own row, whatever the main button does, and one on is not")
  func rowsAsk() throws {
    let asks = { (state: MacIntroductionState) in
      let rows = try permissions(state)
      return rows.map { row in row.ask.map { MainEvent.introduction(.settings($0.event)) } }
    }
    let both = [allow(.accessibility), allow(.screenRecording)]
    #expect(try asks(allowing()) == both)
    #expect(try permissions(allowing()).last?.ask?.title == MacIntroductionWords.allowScreenRecording)
    #expect(try asks(allowing(asked: [.screenRecording])) == both)
    #expect(try asks(allowing(on: [.accessibility], asked: [.screenRecording])) == [nil, allow(.screenRecording)])
    #expect(try asks(allowing(on: [.accessibility], asked: [.screenRecording], reopening: true)) == [nil, nil])
  }

  @Test("Screen Recording asked for on the page is reopened for, and one asked for before is asked for again")
  func reopens() throws {
    let before = allowing(on: [.accessibility], ever: [.screenRecording])
    #expect(before.frame.main?.event == allow(.screenRecording))
    let asked = allowing(on: [.accessibility], asked: [.screenRecording])
    #expect(asked.frame.main?.title == SettingsWords.reopen)
    #expect(asked.frame.main?.event == .introduction(.settings(.reopen)))
    let reopening = allowing(on: [.accessibility], asked: [.screenRecording], reopening: true)
    #expect(reopening.frame.main == nil)
    #expect(try permissions(reopening).last?.standing == .asked)
    #expect(try permissions(reopening).last?.detail == SettingsWords.reopening)
  }

  @Test("Screen Recording on, yet refused until Echo reopens, is still the one to do, with Reopen alone")
  func refusedPicture() throws {
    let both = Set(Permission.allCases)
    let refused = allowing(on: both, pictureBlocked: true)
    #expect(refused.frame.line == MacIntroductionWords.oneToGo)
    #expect(refused.frame.main?.title == SettingsWords.reopen)
    #expect(refused.frame.main?.event == .introduction(.settings(.reopen)))
    #expect(refused.frame.quiet == IntroductionPresenter.onward(IntroductionWords.notNow, ready: false))
    let row = try #require(try permissions(refused).last)
    #expect(row.standing == .present)
    #expect(row.detail == SettingsWords.cantBeSeen)
    #expect(row.ask == nil)
    let reopening = allowing(on: both, pictureBlocked: true, reopening: true)
    #expect(reopening.frame.main == nil)
    #expect(try permissions(reopening).last?.detail == SettingsWords.reopening)
  }

  @Test("the page of permissions says how many are left, and Not Now goes once none is")
  func permissionsLeft() {
    let words = MacIntroductionWords.self
    let notNow = IntroductionPresenter.onward(IntroductionWords.notNow, ready: false)
    let shared = [allowing(), allowing(on: [.accessibility]), allowing(on: [.accessibility, .screenRecording])]
    #expect(shared.map(\.frame.line) == [words.allowLine, words.oneToGo, words.bothOn])
    #expect(shared.map(\.frame.quiet) == [notNow, notNow, nil])
    let seeing = [allowing(shares: false), allowing(on: [.accessibility], shares: false)]
    #expect(seeing.map(\.frame.line) == [words.shortcutsLine, words.shortcutsOn])
    #expect(seeing.map(\.frame.quiet) == [notNow, nil])
  }

  @Test("with both permissions on, the page says devices can use this Mac only once sharing has started")
  func bothOnBeforeSharing() {
    let waiting = state(.allow) { facts, window in
      facts.sharingWaits = true
      window.permissions = Dictionary(uniqueKeysWithValues: Permission.allCases.map { ($0, true) })
    }
    #expect(waiting.frame.line == MacIntroductionWords.bothOnAlone)
    #expect(waiting.frame.main == IntroductionPresenter.onward(IntroductionWords.next, ready: true))
  }

  @Test("Done is the blue button only once a device is paired, and until then the first Pair that can be pressed is")
  func done() throws {
    let macs = { (change: @escaping (inout MacIntroductionFacts, inout MainFacts) -> Void) in
      let page = state(.add) { facts, window in
        facts.directory = found("Studio", "iMac")
        change(&facts, &window)
      }
      let shown = try devices(page).macs
      return (shown.map(\.isMain), page.frame.main?.takesReturn)
    }
    #expect(try macs { _, _ in } == ([true, false], false))
    #expect(try macs { $1.opening = "studio.local" } == ([false, false], false))
    #expect(try macs { facts, _ in facts.directory.paired = [phone] } == ([false, false], true))
    #expect(try macs { facts, _ in facts.problem = .link(.cantListen) } == ([false, false], false))
  }

  @Test("the last page's button is Done whether or not anything is paired, and its line says once something is")
  func doneSaysPaired() {
    let done = IntroductionPresenter.onward(IntroductionWords.done, ready: true)
    #expect(state(.add).frame.main == IntroductionPresenter.onward(IntroductionWords.done, ready: false))
    #expect(state(.add).frame.quiet == nil)
    #expect(state(.add).frame.line == MacIntroductionWords.pairOne)
    for device in [phone, attic, work] {
      let paired = state(.add) { facts, _ in facts.directory.paired = [device] }
      #expect(paired.frame.main == done)
      #expect(paired.frame.line == MacIntroductionWords.addAnother)
    }
    let seeing = state(.add, shares: false) { facts, _ in facts.directory.paired = [phone] }
    #expect(seeing.frame.line == MacIntroductionWords.pairOne)
  }

  @Test("over a problem that can be put right no page is ready, and going on isn't the thing to do")
  func neverReadyOverProblem() {
    let words = MacIntroductionWords.self
    let on = Set(Permission.allCases)
    let paired = { (problem: Problem) in
      state(.add) { facts, _ in (facts.directory.paired, facts.problem) = ([phone], problem) }
    }
    let held = [allowing(on: on, problem: .link(.cantListen)), paired(.link(.cantListen))]
    #expect(held.map(\.frame.line) == [words.bothOnAlone, words.pairOne])
    #expect(held.map(\.frame.main?.event) == [.introduction(.next), .introduction(.next)])
    #expect(held.map(\.frame.main?.isProminent) == [false, false])
    #expect(allowing(on: on, reopening: true, problem: .link(.overfull)).frame.line == words.bothOnAlone)
    #expect(allowing(problem: .link(.cantListen)).frame.main?.isProminent == true)
    let told = [allowing(on: on, problem: .pairAgain), paired(.pairAgain)]
    #expect(told.map(\.frame.line) == [words.bothOn, words.addAnother])
    #expect(told.map(\.frame.main?.isProminent) == [true, true])
  }

  @Test("on the last page a shared Mac shows a code for a phone, and one that only sees others shows none")
  func codeOnlyWhereShared() throws {
    #expect(try devices(state(.add)).phone != nil)
    let seeing = state(.add, shares: false)
    #expect(try devices(seeing).getEcho == IntroductionWords.getEcho)
    #expect(try devices(seeing).phone == nil)
  }

  @Test(
    "sharing that couldn't start is said with its way forward, in place of any note",
    arguments: [IntroductionStep.allow, .add]
  )
  func problem(step: IntroductionStep) {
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
    #expect(opening.map(\.detail) == [MacWords.connecting, MacWords.ready])
    #expect(opening.map(\.canPair) == [false, false])
    let started = try macs { $0.visit = visit(.connecting, connectingShown: false) }
    #expect(started == opening)
    let closed = try macs { $0.reopening = true }
    #expect(closed.map(\.canPair) == [false, false])
  }

  @Test("those paired come first and say which way they open, one that may only open this Mac keeps Pair, each once")
  func order() throws {
    let admitted = PairedMac(name: "Studio", address: nil, key: .sample("studio"), mayConnectHere: true)
    let loft = PairedMac(name: "Loft", address: "loft.local", key: .sample("loft"), mayConnectHere: true)
    let directory = found("Studio", "iMac", "Work", paired: [work, loft, attic, phone, admitted])
    let macs = try devices(state(.add) { facts, _ in facts.directory = directory }).macs
    #expect(macs.map(\.mac.name) == ["Work", "Loft", "Studio", "iMac", "Attic"])
    #expect(macs.map(\.end) == [.paired, .paired, .pair, .pair, .none])
    let words = MacIntroductionWords.self
    let details = [words.opensHere, words.opensBoth, words.canOpenThisMac, MacWords.ready, words.canOpenThisMac]
    #expect(macs.map(\.mac.detail) == details)
    #expect(macs.map(\.mac.canPair) == [false, false, true, true, false])

    let seeing = try devices(state(.add, shares: false) { facts, _ in facts.directory = directory }).macs
    #expect(seeing.map(\.mac.name) == ["Work", "Loft", "Studio", "iMac"])
    #expect(seeing.map(\.mac.detail) == [words.opensHere, words.opensHere, MacWords.ready, MacWords.ready])
  }

  @Test("the iPhone or iPad paired last is named on its row, by the name chosen for it, and never among the Macs")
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
    #expect(page.phone?.joined == MacIntroductionWords.joined("Pocket"))
    #expect(page.macs.map(\.mac.name) == ["Attic"])
    #expect(try devices(state(.add)).phone?.joined == nil)
  }

  @Test("with no Mac it says it looks, between two looks too, and with one only during a look, else Look Again")
  func looking() throws {
    let page = { (hasRow: Bool, looking: Bool) in
      try devices(
        state(.add) { facts, window in
          facts.directory = hasRow ? found("Studio") : MacDirectory()
          window.looking = looking
        }
      )
    }
    #expect(try page(false, false).notice?.line.title == MacIntroductionWords.looking)
    #expect(try page(false, false).notice?.isLooking == true)
    #expect(try page(true, false).notice == nil)
    #expect(try page(false, false).look?.isLooking == true)
    #expect(try page(true, true).look?.isLooking == true)
    #expect(try page(true, false).look?.isLooking == false)
    #expect(try page(true, false).look?.press == .lookAgain)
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
    for hasRow in [true, false] {
      let alone = try page(hasRow, false)
      #expect(alone.notice?.line.title == IntroductionWords.cantLook)
      #expect(alone.look == nil)
      let tailscale = try page(hasRow, true)
      #expect(tailscale.notice?.line.title == MacIntroductionWords.cantLookHere)
      #expect(tailscale.notice?.isLooking == false)
      #expect(tailscale.look != nil)
    }
  }

  @Test("Tailscale is offered only while it has a step: to get it, or, once a look found no Mac there, to open it")
  func tailscale() throws {
    let offered = { (change: @escaping (inout MacIntroductionFacts) -> Void) in
      try devices(state(.add) { facts, _ in change(&facts) })
    }
    #expect(try offered { $0.hasTailscale = false }.elsewhere?.action.event == .getTailscale)
    #expect(try offered { $0.lastLook = .held }.elsewhere?.action.event == .openTailscale)
    #expect(try offered { _ in }.elsewhere == nil)
    let there = FoundMac(name: "Work", address: "work", online: false)
    let listed = try offered { facts in
      facts.lastLook = .held
      facts.directory.onTailnet = [there]
    }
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
