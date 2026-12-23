import EchoFront
import EchoLink
import EchoTestSupport
import EchoUI
import EchoViewer
import Foundation
import Testing

@testable import EchoMobile

@MainActor
struct MobileIntroductionPresenterTests {
  private let heard = NearbyLook.Browse.underWay(after: .milliseconds(20))

  private func mac(_ name: String) -> ListedMac {
    ListedMac(
      id: "\(name).local",
      name: name,
      address: "\(name).local",
      online: nil,
      sharing: true,
      otherKey: false
    )
  }

  // Finding a Mac on an iPhone that can scan, with nothing found yet.
  private func finding(_ macs: [ListedMac] = [], last: NearbyLook.Browse?) -> MobileIntroductionFacts {
    MobileIntroductionFacts(step: .find, here: .iPhone, macs: macs, last: last)
  }

  private func page(_ facts: MobileIntroductionFacts) throws -> MobileIntroductionState {
    try #require(MobileIntroductionPresenter.state(facts))
  }

  @Test("the welcome and the Mac's page say iPhone on an iPhone, and iPad on an iPad")
  func namesTheDevice() throws {
    let phone = try page(MobileIntroductionFacts(step: .welcome, here: .iPhone))
    let pad = try page(MobileIntroductionFacts(step: .welcome, here: .iPad))
    #expect(phone.frame.line == "See your Mac's screen here, and use it with your fingers or a keyboard.")
    #expect(pad.frame.line == "See your Mac's screen here, and use it with your keyboard, trackpad or fingers.")
    let onPhone = try page(MobileIntroductionFacts(step: .onMac, here: .iPhone)).frame.line
    let onPad = try page(MobileIntroductionFacts(step: .onMac, here: .iPad)).frame.line
    #expect(onPhone == "Echo has to be open there too. Then it can be found from this iPhone.")
    #expect(onPad == onPhone.replacing("iPhone", with: "iPad"))
  }

  @Test("the Mac's page has its two steps, where to get Echo, and Continue on Return")
  func onMac() throws {
    let shown = try page(MobileIntroductionFacts(step: .onMac, here: .iPhone))
    guard case .onMac(let steps, _, let get) = shown.body else {
      Issue.record("no steps")
      return
    }
    #expect(
      steps.map { String($0.characters) } == [
        "Open Echo on your Mac.", "Choose Share this Mac, then Continue. It's in Echo's menu too.",
      ]
    )
    #expect(get == "No Echo there yet? It's at echotail.net.")
    #expect(shown.frame.main?.title == "Continue")
    #expect(shown.frame.main?.takesReturn == true)
  }

  @Test("a Mac found shows whatever the last look says, then Local Network off, then none, then asking or looking")
  func order() throws {
    #expect(try page(finding([mac("Studio")], last: .refused)).frame.title == "Found a Mac")
    #expect(try page(finding(last: .refused)).frame.title == "Echo can't look around")
    #expect(try page(finding(last: heard)).frame.title == "No Mac yet")
    #expect(try page(finding(last: .failed("no network"))).frame.title == "No Mac yet")
    #expect(try page(finding(last: nil)).frame.title == "Find your Mac")
    var looking = finding(last: nil)
    looking.looking = true
    #expect(try page(looking).frame.title == "Looking for your Mac")
  }

  @Test("under the system's question, which makes the scene inactive, the page asks and the mark waits out of sight")
  func asking() throws {
    var facts = finding(last: nil)
    facts.looking = true
    #expect(try page(facts).frame.mark == .looking)
    facts.isActive = false
    #expect(try page(facts).frame.title == "Find your Mac")
    #expect(try page(facts).frame.mark == .hidden)
  }

  @Test("a look held by the system's question never says No Mac yet, and one after it looks")
  func held() throws {
    #expect(try page(finding(last: .held)).frame.title == "Find your Mac")
    var again = finding(last: .held)
    again.looking = true
    #expect(try page(again).frame.title == "Looking for your Mac")
  }

  @Test("once a look found none, a later one keeps the page, its steps and its rings")
  func laterLook() throws {
    var facts = finding(last: heard)
    let none = try page(facts)
    facts.looking = true
    #expect(try page(facts) == none)
    #expect(none.body == .noneYet(steps: MobileIntroductionWords.steps))
    #expect(none.frame.mark == .looking)
  }

  @Test("while finding a Mac each state has a way on, Not Now, and Back")
  func waysOut() throws {
    var looking = finding(last: nil)
    looking.looking = true
    let scanning = [
      finding([mac("Studio")], last: heard), finding(last: heard), finding(last: nil), finding(last: .held), looking,
    ]
    for facts in scanning {
      let frame = try page(facts).frame
      #expect(
        frame.main == IntroductionButton(title: "Scan a Code Instead", event: .introduction(.scan))
      )
      #expect(frame.quiet == IntroductionButton(title: "Not Now", event: .introduction(.next)))
      #expect(frame.back?.event == .introduction(.back))
    }
  }

  @Test("with Local Network off the way on is Open Settings, never a scan, and Not Now stays")
  func localNetworkOff() throws {
    let frame = try page(finding(last: .refused)).frame
    #expect(
      frame.main
        == IntroductionButton(title: "Open Settings", event: .introduction(.openSystemSettings), isProminent: true)
    )
    #expect(frame.quiet?.event == .introduction(.next))
    #expect(frame.mark == .still)
  }

  @Test("where the device can't scan no word speaks of scanning, and the button opens the other ways")
  func cantScan() throws {
    var looking = finding(last: nil)
    looking.looking = true
    for facts in [finding([mac("Studio")], last: heard), finding(last: heard), finding(last: nil), looking] {
      var facts = facts
      facts.canScan = false
      let frame = try page(facts).frame
      #expect(frame.main?.title == "Other Ways to Add a Mac")
      #expect(frame.main?.event == .introduction(.scan))
      #expect(!frame.line.localizedCaseInsensitiveContains("scan"))
    }
  }

  @Test("one Mac found is listed on this network with a green dot, and its Pair answers Return")
  func found() throws {
    let shown = try page(finding([mac("Studio")], last: heard))
    guard case .found(let macs, let pair, let takesReturn, _, let look) = shown.body else {
      Issue.record("no Mac listed")
      return
    }
    #expect(macs.map(\.name) == ["Studio"])
    #expect(macs.map(\.detail) == ["On this network"])
    #expect(macs.map(\.dot) == [.live])
    #expect(macs.map(\.canPair) == [true])
    #expect(pair == "Pair")
    #expect(takesReturn)
    #expect(look == LookAgainState(title: "Look Again", isLooking: false))
    #expect(shown.frame.mark == .still)
  }

  @Test("of several Macs found none answers Return, and one already paired isn't listed")
  func foundSome() throws {
    var paired = mac("Office")
    paired.pairedKey = .sample("Office")
    let shown = try page(finding([mac("Studio"), paired, mac("Desk")], last: heard))
    guard case .found(let macs, _, let takesReturn, _, _) = shown.body else {
      Issue.record("no Mac listed")
      return
    }
    #expect(macs.map(\.name) == ["Studio", "Desk"])
    #expect(!takesReturn)
    #expect(shown.frame.title == "Found some Macs")
    #expect(try page(finding([paired], last: heard)).frame.title == "No Mac yet")
  }

  @Test("just after Pair that Mac's row says Connecting…, and no Pair can be pressed or answers Return")
  func opening() throws {
    var facts = finding([mac("Studio"), mac("Desk")], last: heard)
    var visit = VisitShown.studio(.connecting, choiceID: "Studio.local")
    visit.chrome = .studioChrome(.connecting, connecting: false)
    facts.visit = visit
    guard case .found(let macs, _, _, _, _) = try page(facts).body else {
      Issue.record("no Mac listed")
      return
    }
    #expect(macs.map(\.detail) == ["Connecting…", "On this network"])
    #expect(macs.map(\.canPair) == [false, false])
    facts.macs = [mac("Studio")]
    guard case .found(_, _, let takesReturn, _, _) = try page(facts).body else {
      Issue.record("no Mac listed")
      return
    }
    #expect(!takesReturn)
  }

  @Test("a visit that says something has the page it began on, whichever that is, with its message")
  func pairing() throws {
    let comparing = VisitShown.studio(.waiting(SampleCode.code, matched: false), choiceID: "Studio.local")
    for step in IntroductionProgress.mobile {
      let shown = try page(MobileIntroductionFacts(step: step, here: .iPhone, visit: comparing))
      #expect(shown.frame.step == step)
      #expect(shown.frame.title == comparing.chrome.message?.title)
      #expect(shown.body == comparing.chrome.message.map(MobileIntroductionState.Body.pairing))
    }
  }

  @Test("no page stands over a visit's picture")
  func picture() {
    var facts = finding([mac("Studio")], last: heard)
    facts.visit = .studio(.connected(.studio), choiceID: "Studio.local")
    #expect(MobileIntroductionPresenter.state(facts) == nil)
  }
}
