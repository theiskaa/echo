import EchoFront
import EchoHost
import EchoLink
import EchoTestSupport
import EchoUI
import EchoWire
import Foundation
import Testing

@testable import EchoApp

@MainActor
struct PanelPresenterTests {

  private func panel(
    macs: [ListedMac] = [],
    host: HostState = HostState(),
    connection: Connection = .idle,
    problem: Problem? = nil,
    looking: Bool = false,
    visiting: String? = nil
  ) -> PanelState {
    PanelPresenter.state(
      PanelFacts(
        sharing: true,
        host: host,
        since: nil,
        macs: macs,
        connection: connection,
        problem: problem,
        looking: looking,
        visiting: visiting,
        now: .now
      )
    )
  }

  @Test("while an install hands sharing over, its switch can't be changed and says Echo is updating")
  func handingOver() {
    #expect(panel().canShare)
    var facts = PanelFacts(
      sharing: true,
      host: HostState(),
      since: nil,
      macs: [],
      connection: .idle,
      problem: nil,
      now: .now
    )
    facts.handingOver = true
    let state = PanelPresenter.state(facts)
    #expect(!state.canShare)
    #expect(state.isSharing)
    #expect(state.shareDetail == UpdateWords.reopening)
  }

  @Test("the row that pairs an iPhone or iPad shows only while this Mac is shared, as only then is there a code")
  func pairsWhileShared() {
    #expect(panel().pairCode == PairCodeWords.menu)
    let notShared = PanelPresenter.state(
      PanelFacts(
        sharing: false,
        host: HostState(),
        since: nil,
        macs: [],
        connection: .idle,
        problem: nil,
        now: .now
      )
    )
    #expect(notShared.pairCode == nil)
  }

  private func listed(
    _ name: String,
    at address: String,
    online: Bool? = true,
    sharing: Bool? = true,
    otherKey: Bool = false
  ) -> ListedMac {
    ListedMac(id: address, name: name, address: address, online: online, sharing: sharing, otherKey: otherKey)
  }

  @Test("an empty list says Looking while a look is under way, and what to do once it ends")
  func emptyWhileLooking() {
    let looking = panel(looking: true)
    #expect(looking.isLooking)
    #expect(!looking.isEmpty)
    let ended = panel(looking: false)
    #expect(!ended.isLooking)
    #expect(ended.isEmpty)
    #expect(ended.emptyTitle == MenuWords.noMacsTitle)
    #expect(ended.openSetup == MenuWords.openSetup)
    let found = panel(macs: [listed("work", at: "work.ts.net", sharing: nil)], looking: true)
    #expect(!found.isLooking)
    #expect(!found.isEmpty)
  }

  @Test("the Mac using this one comes first, saying whether it watches or controls, since when, and Stop")
  func person() {
    let since = Date(timeIntervalSinceReferenceDate: 0)
    let time = since.formatted(date: .omitted, time: .shortened)
    var host = HostState()
    host.viewer = "work"
    host.viewerMayControl = false
    let watching = PanelPresenter.state(
      PanelFacts(
        sharing: true,
        host: host,
        since: since,
        macs: [],
        connection: .idle,
        problem: nil,
        now: .now
      )
    )
    #expect(watching.person?.name == "work")
    #expect(watching.person?.stop == MenuWords.stop)
    #expect(watching.person?.detail == MenuWords.watching(since: time))
    host.viewerMayControl = true
    let controlling = PanelPresenter.state(
      PanelFacts(
        sharing: true,
        host: host,
        since: since,
        macs: [],
        connection: .idle,
        problem: nil,
        now: .now
      )
    )
    #expect(controlling.person?.detail == MenuWords.controlling(since: time))
  }

  @Test("the Mac using this one is named and drawn as chosen for its key")
  func personLook() {
    let key = KeyHash(bytes: Data("work".utf8))
    var looks = MacLooks()
    looks.keep(MacLook(name: "Desk", icon: .macMini), for: ListedMac.choiceID(key: key))
    var host = HostState()
    host.viewer = "work"
    host.viewerKey = key
    let person = PanelPresenter.state(
      PanelFacts(
        sharing: true,
        host: host,
        since: nil,
        macs: [],
        connection: .idle,
        problem: nil,
        looks: looks,
        now: .now
      )
    )
    .person
    #expect(person?.name == "Desk")
    #expect(person?.symbol == MacIcon.macMini.symbol)
  }

  @Test("the device using this Mac is drawn as what it said it is, whatever its name says")
  func personDevice() {
    func symbol(_ name: String, _ device: ViewerKind) -> String? {
      var host = HostState()
      host.viewer = name
      host.viewerDevice = device
      return PanelPresenter.state(
        PanelFacts(
          sharing: true,
          host: host,
          since: nil,
          macs: [],
          connection: .idle,
          problem: nil,
          looks: MacLooks(),
          now: .now
        )
      )
      .person?
      .symbol
    }
    #expect(symbol("Studio", .iPad) == MacIcon.iPad.symbol)
    #expect(symbol("Maya’s iPad", .mac) == MacIcon.laptop.symbol)
    #expect(symbol("Maya’s MacBook", .iPhone) == MacIcon.iPhone.symbol)
  }

  @Test("the person row carries the banner's fix line")
  func personFix() {
    let since = Date(timeIntervalSinceReferenceDate: 0)
    let time = since.formatted(date: .omitted, time: .shortened)
    var host = HostState()
    host.viewer = "work"
    host.viewerMayControl = true
    func person() -> PanelPerson? {
      let panel = PanelPresenter.state(
        PanelFacts(
          sharing: true,
          host: host,
          since: since,
          macs: [],
          connection: .idle,
          problem: nil,
          now: .now
        )
      )
      return panel.person
    }
    #expect(person()?.fix == nil)
    host.controlBlocked = true
    #expect(person()?.detail == SharingWords.watchingOnly(since: time))
    #expect(person()?.fix == SharingWords.needsAccessibility)
    host.pictureBlocked = true
    #expect(person()?.detail == SharingWords.connected(since: time))
    #expect(person()?.fix == SharingWords.needsScreenRecording)
    // A Mac only allowed to watch misses nothing without Accessibility.
    host.pictureBlocked = false
    host.viewerMayControl = false
    #expect(person()?.detail == MenuWords.watching(since: time))
    #expect(person()?.fix == nil)
  }

  @Test("the person row says the Mac sees nothing, else that it only watches, else whether it controls, never a drop")
  func personWords() {
    let since = Date(timeIntervalSinceReferenceDate: 0)
    let time = since.formatted(date: .omitted, time: .shortened)
    let dropped = Transferred(name: "report.pdf", count: 1, way: .arrived, number: 1)
    let screenRecording = "Echo needs Screen Recording to share it."
    let accessibility = "To let it control this Mac, turn on Accessibility for Echo."
    let cases: [(HostState, MacLooks, String, String, String?, String?)] = [
      (.using(controls: false), MacLooks(), "work", "Watching · since \(time)", nil, nil),
      (.using(controls: true), MacLooks(), "work", "Controlling · since \(time)", nil, nil),
      (
        .using(controls: true, noControl: true), MacLooks(), "work", "Watching only · since \(time)", accessibility, nil
      ),
      (.using(controls: false, noControl: true), MacLooks(), "work", "Watching · since \(time)", nil, nil),
      (.using(controls: false, noPicture: true), MacLooks(), "work", "Connected · since \(time)", screenRecording, nil),
      (
        .using(controls: true, noPicture: true, noControl: true, hears: true, transferred: dropped), HostState.renamed,
        "Desk", "Connected · since \(time)", screenRecording, "Hears this Mac's sound"
      ),
      (
        .using(controls: true, transferred: dropped), HostState.renamed, "Desk", "Controlling · since \(time)", nil, nil
      ),
      (
        .using(controls: false, hears: true), MacLooks(), "work", "Watching · since \(time)", nil,
        "Hears this Mac's sound"
      ),
    ]
    for (host, looks, name, detail, fix, hearing) in cases {
      let person = PanelPresenter.state(
        PanelFacts(sharing: true, host: host, since: since, macs: [], connection: .idle, looks: looks, now: .now)
      )
      .person
      #expect(person?.name == name)
      #expect(person?.detail == detail)
      #expect(person?.fix == fix)
      #expect(person?.hearing == hearing)
    }
  }

  @Test("the glyph is in use while a Mac is on this one, breathing while one asks or opens, dim when wanted but off")
  func glyph() {
    var host = HostState()
    #expect(PanelPresenter.glyph(sharing: false, host: host, connection: .idle) == .idle)
    #expect(PanelPresenter.glyph(sharing: true, host: host, connection: .idle) == .sharing)
    #expect(PanelPresenter.glyph(sharing: false, wanted: true, host: host, connection: .idle) == .notShared)
    #expect(PanelPresenter.glyph(sharing: true, wanted: true, host: host, connection: .idle) == .sharing)
    #expect(PanelPresenter.glyph(sharing: true, host: host, connection: .opening("a")) == .connecting)
    host.request = PairingRequest(name: "work", code: SampleCode.code, device: .mac)
    #expect(PanelPresenter.glyph(sharing: true, host: host, connection: .idle) == .connecting)
    host.viewer = "work"
    #expect(PanelPresenter.glyph(sharing: true, host: host, connection: .idle) == .inUse)
  }

  @Test("while the Mac using this one hears it, the panel and the menu bar say so by its name, with Stop Sound")
  func hearing() {
    var host = HostState()
    host.viewer = "work"
    let facts = {
      PanelFacts(sharing: true, host: host, since: .now, macs: [], connection: .idle, problem: nil, now: .now)
    }
    #expect(PanelPresenter.state(facts()).person?.hearing == nil)
    host.viewerHears = true
    let person = PanelPresenter.state(facts()).person
    #expect(person?.hearing == MenuWords.hearsSound)
    #expect(person?.stopSound == MenuWords.stopSound)
    let glyph = PanelPresenter.glyph(sharing: true, host: host, connection: .idle)
    #expect(glyph == .hearing("work"))
    #expect(glyph.spoken == MenuWords.hearing("work"))
  }

  @Test("choices that couldn't be read at launch are a line with no button, as Settings is where they are checked")
  func choicesUnread() {
    let state = panel(problem: .choicesUnread)
    #expect(state.problemLine == MenuWords.choicesUnread)
    #expect(state.callout == nil)
  }

  @Test("sharing that couldn't start is a callout with Try Again")
  func cantListen() {
    let state = panel(problem: .link(.cantListen))
    #expect(state.callout?.title == MenuWords.sharingCouldntStart)
    #expect(state.callout?.detail == MenuWords.anotherCopy)
    #expect(state.callout?.actions == [.init(title: MenuWords.tryAgain, event: .share(true), isPrimary: true)])
    #expect(state.problemLine == nil)
  }

  @Test("the Macs to pair again, for a new key or a lost list, are a callout with why, Show Macs and Done")
  func pairAgain() {
    let reasons = [(Problem.pairAgain, MenuWords.pairAgainDetail), (.listLost, MenuWords.listLostDetail)]
    for (problem, why) in reasons {
      let state = panel(problem: problem)
      #expect(state.callout?.title == MenuWords.pairAgainTitle)
      #expect(state.callout?.detail == why)
      #expect(
        state.callout?.actions == [
          .init(title: MenuWords.showMacs, event: .showMacs), .init(title: MenuWords.done, event: .pairAgainSeen),
        ]
      )
    }
  }

  @Test("a failed reopen is a callout with Quit Echo; a key or list problem stays one line")
  func lines() {
    let reopen = panel(problem: .reopenFailed)
    #expect(reopen.callout?.title == MenuWords.couldntReopen)
    #expect(reopen.callout?.actions == [.init(title: MenuWords.quit, event: .quit)])
    for error in [LinkError.identityUnavailable, .pairedMacsUnsaved] {
      let state = panel(problem: .link(error))
      #expect(state.callout == nil)
      #expect(state.problemLine == error.description)
    }
    #expect(panel().callout == nil)
    #expect(panel().problemLine == nil)
  }
}
