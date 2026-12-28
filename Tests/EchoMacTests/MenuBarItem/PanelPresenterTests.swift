import EchoFront
import EchoHost
import EchoLink
import EchoTestSupport
import EchoUI
import EchoWire
import Foundation
import Testing

@testable import EchoMac

@MainActor
struct PanelPresenterTests {

  private func panel(
    macs: [ListedMac] = [],
    most: Int = .max,
    host: HostState = HostState(),
    connection: Connection = .idle,
    problem: Problem? = nil,
    looking: Bool = false,
    visiting: String? = nil,
    visit: VisitShown? = nil,
    sharing: Bool = true,
    since: Date? = nil,
    looks: MacLooks = MacLooks(),
    handingOver: Bool = false,
    permissions: [Permission: Bool] = [:],
    macOS: OperatingSystemVersion = .tahoe
  ) -> PanelState {
    var facts = PanelFacts(
      sharing: sharing,
      host: host,
      since: since,
      macs: macs,
      most: most,
      connection: connection,
      problem: problem,
      looking: looking,
      visiting: visiting,
      visit: visit,
      looks: looks,
      now: .now,
      macOS: macOS
    )
    facts.handingOver = handingOver
    facts.permissions = permissions
    return PanelPresenter.state(facts)
  }

  @Test("while an install hands sharing over, its switch can't be changed and says Echo is updating")
  func handingOver() {
    #expect(panel().canShare)
    let state = panel(handingOver: true)
    #expect(!state.canShare)
    #expect(state.isSharing)
    #expect(state.shareDetail == UpdateWords.reopening)
  }

  @Test("the row that pairs an iPhone or iPad shows only while this Mac is shared, as only then is there a code")
  func pairsWhileShared() {
    #expect(panel().pairCode == PairCodeWords.menu)
    let notShared = panel(sharing: false)
    #expect(notShared.pairCode == nil)
  }

  private func listed(
    _ name: String,
    at address: String,
    online: Bool? = true,
    sharing: Bool? = true,
    otherKey: Bool = false,
    key: KeyHash? = nil
  ) -> ListedMac {
    ListedMac(
      id: address,
      name: name,
      address: address,
      online: online,
      sharing: sharing,
      otherKey: otherKey,
      pairedKey: key
    )
  }

  @Test(
    "past the most it lists, the panel keeps the Mac open here, then the person's own, those that open first",
    arguments: [
      (1, ["Desk"], "6 more are in Echo"),
      (3, ["Desk", "Garage", "Studio"], "4 more are in Echo"),
      (5, ["Desk", "Attic", "Archive", "Garage", "Studio"], "2 more are in Echo"),
      (6, ["Shed", "Desk", "Attic", "Archive", "Garage", "Studio"], "1 more is in Echo"),
      (7, ["Shed", "Desk", "Attic", "Archive", "Garage", "Studio", "Kiosk"], nil),
    ]
  )
  func most(_ most: Int, names: [String], more: String?) {
    let macs = [
      listed("Shed", at: "shed", online: false, key: .sample("Shed")),
      listed("Desk", at: "desk", sharing: false, key: .sample("Desk")),
      listed("Attic", at: "attic", online: nil, sharing: false, key: .sample("Attic")),
      listed("Archive", at: "archive", otherKey: true, key: .sample("Archive")),
      listed("Garage", at: "garage", sharing: nil, key: .sample("Garage")),
      listed("Studio", at: "studio", key: .sample("Studio")),
      listed("Kiosk", at: "kiosk"),
    ]
    for state in [
      panel(macs: macs, most: most, visiting: "desk"), panel(macs: macs, most: most, connection: .opening("desk")),
    ] {
      #expect(state.macs.map(\.name) == names)
      #expect(state.more == more)
    }
  }

  @Test("the Mac open here keeps its row, and the others say Switch, when a look lists it at another address")
  func visitMoved() {
    let moved = listed("Office", at: "office.local", key: .sample("Office"))
    let visit = VisitShown.office(address: "office.ts.net", choiceID: moved.choiceID)
    let macs = [listed("Studio", at: "studio.local"), moved]
    let open = panel(macs: macs, visiting: "office.ts.net", visit: visit).macs
    #expect(open.map(\.detail) == [MacWords.sharing, MacWords.openHere])
    #expect(open.map(\.open) == [MacWords.switchTo, MacWords.show])
    let opening = panel(macs: macs, connection: .opening("office.ts.net"), visit: visit).macs
    #expect(opening.map(\.detail) == [MacWords.sharing, MacWords.connecting])
    let only = panel(macs: macs, most: 1, visiting: "office.ts.net", visit: visit).macs
    #expect(only.map(\.name) == ["Office"])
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
    #expect(ended.addMac == MacWords.pair)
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
    let watching = panel(host: host, since: since)
    #expect(watching.person?.name == "work")
    #expect(watching.person?.stop == MenuWords.stop)
    #expect(watching.person?.detail == MenuWords.watching(since: time))
    host.viewerMayControl = true
    let controlling = panel(host: host, since: since)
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
    let person = panel(host: host, looks: looks).person
    #expect(person?.name == "Desk")
    #expect(person?.symbol == MacIcon.macMini.symbol)
  }

  @Test("the device using this Mac is drawn as what it said it is, whatever its name says")
  func personDevice() {
    func symbol(_ name: String, _ device: ViewerKind) -> String? {
      var host = HostState()
      host.viewer = name
      host.viewerDevice = device
      return panel(host: host).person?.symbol
    }
    #expect(symbol("Studio", .iPad) == MacIcon.iPad.symbol)
    #expect(symbol("Maya’s iPad", .mac) == MacIcon.laptop.symbol)
    #expect(symbol("Maya’s MacBook", .iPhone) == MacIcon.iPhone.symbol)
  }

  @Test("a permission that is off stands over a problem, with Allow…, and the line over both says only sharing is on")
  func need() {
    let off: [Permission: Bool] = [.screenRecording: false]
    let shared = panel(problem: .pairAgain, permissions: off)
    #expect(shared.callouts.map(\.title) == [MainWords.screenRecordingOff, MenuWords.pairAgainTitle])
    #expect(shared.need?.actions.map(\.event) == [.allow(Permission.screenRecording.rawValue)])
    #expect(shared.shareDetail == MainWords.thisMacShared)
    #expect(panel().shareDetail == MenuWords.sharingOn)
    let notShared = panel(sharing: false, permissions: off)
    #expect(notShared.need == nil)
  }

  @Test("Accessibility off is said by the name this Mac's own System Settings has for it")
  func needsByName() {
    let titles = [OperatingSystemVersion.tahoe, .macOS27]
      .map { panel(permissions: [.accessibility: false], macOS: $0).need?.title }
    #expect(titles == ["Accessibility is off", "Device Control and Data Access is off"])
  }

  @Test("the person row says the Mac sees nothing, else that it only watches, else whether it controls, never a drop")
  func personWords() {
    let since = Date(timeIntervalSinceReferenceDate: 0)
    let time = since.formatted(date: .omitted, time: .shortened)
    let dropped = Transferred(name: "report.pdf", count: 1, way: .arrived, number: 1)
    let cases: [(HostState, MacLooks, String, String, String?)] = [
      (.using(controls: false), MacLooks(), "work", "Watching · since \(time)", nil),
      (.using(controls: true), MacLooks(), "work", "Controlling · since \(time)", nil),
      (.using(controls: true, noControl: true), MacLooks(), "work", "Watching only · since \(time)", nil),
      (.using(controls: false, noControl: true), MacLooks(), "work", "Watching · since \(time)", nil),
      (.using(controls: false, noPicture: true), MacLooks(), "work", "Connected · since \(time)", nil),
      (
        .using(controls: true, noPicture: true, noControl: true, hears: true, transferred: dropped), HostState.renamed,
        "Desk", "Connected · since \(time)", "Hears this Mac's sound"
      ),
      (.using(controls: true, transferred: dropped), HostState.renamed, "Desk", "Controlling · since \(time)", nil),
      (.using(controls: false, hears: true), MacLooks(), "work", "Watching · since \(time)", "Hears this Mac's sound"),
    ]
    for (host, looks, name, detail, hearing) in cases {
      let person = panel(host: host, since: since, looks: looks).person
      #expect(person?.name == name)
      #expect(person?.detail == detail)
      #expect(person?.hearing == hearing)
    }
  }

  @Test("the sidebar's one word for the Mac here says it controls this Mac only while it can")
  func doing() {
    let doing = { (host: HostState) in panel(host: host).person?.doing }
    #expect(doing(.using(controls: true)) == "Controlling")
    #expect(doing(.using(controls: false)) == "Watching")
    #expect(doing(.using(controls: true, noControl: true)) == "Watching")
    #expect(doing(.using(controls: true, noPicture: true)) == "Connected")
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

  @Test("the glyph says another Mac is open here once it is, but not over a Mac using this one, or while one connects")
  func glyphVisiting() {
    var host = HostState()
    let glyph = { PanelPresenter.glyph(sharing: $0, host: host, connection: $1, visiting: true) }
    #expect(glyph(true, .idle) == .visiting)
    #expect(glyph(false, .idle) == .visiting)
    #expect(glyph(true, .opening("a")) == .connecting)
    let unshared = PanelPresenter.glyph(sharing: false, wanted: true, host: host, connection: .idle, visiting: true)
    #expect(unshared == .visiting)
    host.viewer = "work"
    #expect(glyph(true, .idle) == .inUse)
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
    #expect(state.callout?.actions == [.init(title: MenuWords.tryAgain, event: .share(true))])
    #expect(state.problemLine == nil)
  }

  @Test("the Macs to pair again, for a new key or a lost list, are a callout with why, Show Devices and Done")
  func pairAgain() {
    let reasons = [(Problem.pairAgain, MenuWords.pairAgainDetail), (.listLost, MenuWords.listLostDetail)]
    for (problem, why) in reasons {
      let state = panel(problem: problem)
      #expect(state.callout?.title == MenuWords.pairAgainTitle)
      #expect(state.callout?.detail == why)
      #expect(
        state.callout?.actions == [
          .init(title: MenuWords.showMacs, event: .openEcho), .init(title: MenuWords.done, event: .pairAgainSeen),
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
