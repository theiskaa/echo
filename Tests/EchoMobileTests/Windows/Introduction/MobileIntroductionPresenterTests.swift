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

  // Finding a Mac on an iPhone.
  private func finding(_ macs: [ListedMac] = [], last: NearbyLook.Browse?) -> MobileIntroductionFacts {
    MobileIntroductionFacts(step: .find, here: .iPhone, macs: macs, last: last)
  }

  private func page(_ facts: MobileIntroductionFacts) throws -> MobileIntroductionState {
    try #require(MobileIntroductionPresenter.state(facts))
  }

  // What to do on the Mac, as the page shows it; nil for none.
  private func help(_ facts: MobileIntroductionFacts) throws -> FindingHelpState? {
    guard case .looking(let row, let help) = try page(facts).body else {
      Issue.record("the page doesn't look")
      return nil
    }
    #expect(row == IntroductionLine(title: "Looking for your Mac…", detail: "On this network"))
    return help
  }

  @Test("the welcome says iPhone on an iPhone, and iPad on an iPad")
  func namesTheDevice() throws {
    let phone = try page(MobileIntroductionFacts(step: .welcome, here: .iPhone))
    let pad = try page(MobileIntroductionFacts(step: .welcome, here: .iPad))
    #expect(phone.frame.line == "See and use your Mac from this iPhone.")
    #expect(pad.frame.line == "See and use your Mac from this iPad.")
  }

  @Test("a Mac found shows whatever the last look says, then Local Network off, and else the page looks")
  func order() throws {
    #expect(try page(finding([mac("Studio")], last: .refused)).frame.title == "Found a Mac")
    #expect(try page(finding(last: .refused)).frame.title == "Echo can't look around")
    for last in [heard, .failed("no network"), .held, nil] {
      #expect(try page(finding(last: last)).frame.title == "Find your Mac")
    }
  }

  @Test("what to do on the Mac comes once a look ended with none, never while the first is under way or held")
  func helpOnceNoneFound() throws {
    for last in [nil, NearbyLook.Browse.held] {
      for looking in [false, true] {
        var facts = finding(last: last)
        facts.looking = looking
        #expect(try help(facts) == nil)
      }
    }
    #expect(try help(finding(last: .failed("no network"))) != nil)
    let help = try #require(try help(finding(last: heard)))
    #expect(help.title == "Not showing up?")
    #expect(
      help.steps.map { String($0.characters) } == [
        "Open Echo on your Mac.", "Turn on Share this Mac, in Echo's menu.",
      ]
    )
    #expect(help.get == "No Echo on your Mac yet? It's at echotail.net.")
  }

  @Test("once a look found none, a later one leaves the page as it is")
  func laterLook() throws {
    var facts = finding(last: heard)
    let none = try page(facts)
    facts.looking = true
    #expect(try page(facts) == none)
  }

  @Test("the title counts the Macs found that aren't paired")
  func countsTheMacs() throws {
    let macs = ["Studio", "Desk", "Office"].map(mac)
    for (count, title) in [1: "Found a Mac", 2: "Found 2 Macs", 3: "Found 3 Macs"] {
      #expect(try page(finding(Array(macs.prefix(count)), last: heard)).frame.title == title)
    }
  }

  @Test("the foot, Back and the mark are the same while the page looks, once none is found and once one is")
  func sameFoot() throws {
    let looking = try page(finding(last: nil)).frame
    #expect(looking.main == IntroductionButton(title: "Other Ways to Add a Mac", event: .introduction(.scan)))
    #expect(looking.quiet == IntroductionButton(title: "Not Now", event: .introduction(.next)))
    #expect(looking.back?.event == .introduction(.back))
    #expect(looking.mark == .small)
    for facts in [finding(last: heard), finding([mac("Studio")], last: heard)] {
      let frame = try page(facts).frame
      #expect(frame.main == looking.main)
      #expect(frame.quiet == looking.quiet)
      #expect(frame.back == looking.back)
      #expect(frame.mark == looking.mark)
    }
  }

  @Test("with Local Network off the way on is Open Settings, never a scan, and Not Now stays")
  func localNetworkOff() throws {
    let shown = try page(finding(last: .refused))
    #expect(
      shown.frame.main
        == IntroductionButton(title: "Open Settings", event: .introduction(.openSystemSettings), isProminent: true)
    )
    #expect(shown.frame.quiet?.event == .introduction(.next))
    #expect(shown.frame.mark == .small)
    #expect(shown.body == .nothing)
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
    #expect(shown.frame.title == "Found 2 Macs")
    #expect(try page(finding([paired], last: heard)).frame.title == "Find your Mac")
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
