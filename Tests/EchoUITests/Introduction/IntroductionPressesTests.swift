import Testing

@testable import EchoUI

struct IntroductionPressesTests {
  private typealias Ground = IntroductionPresses.Ground

  private static let start = ContinuousClock.now
  private static let hello = page(PreviewStates.introductionWelcome)

  private static func page(_ frame: IntroductionFrameState, rows: [String] = []) -> Ground {
    Ground(frame: frame, rows: rows, hasOpened: true)
  }

  private static func finding(_ rows: [String]) -> Ground {
    page(PreviewStates.introductionLooking, rows: rows)
  }

  private static func devices(_ devices: MacDevicesState, problem: WarningRowState? = nil) -> Ground {
    finding(MacIntroductionState(frame: PreviewStates.macAdd.frame, body: .devices(devices), problem: problem).rows)
  }

  private static func pairing(_ message: ViewerMessage) -> Ground {
    page(PreviewStates.introductionFrame(for: message))
  }

  // Presses that have counted for a while on `first`, then what a second one would land on, five seconds in.
  private static func presses(from first: Ground, to second: Ground) -> IntroductionPresses {
    var presses = IntroductionPresses()
    presses.land(on: first, at: start)
    presses.land(on: second, at: start + .seconds(5))
    return presses
  }

  private static func rests(_ presses: IntroductionPresses) -> Bool {
    !presses.count(at: start + .milliseconds(5400)) && presses.count(at: start + .milliseconds(5401))
  }

  @Test("a double press on Get Started can't act on the next page unseen, even where its buttons do the same")
  func nextPage() {
    let next = PreviewStates.variant(PreviewStates.introductionWelcome) { $0.step = .use }
    #expect(Self.rests(Self.presses(from: Self.hello, to: Self.page(next))))
  }

  @Test("either button at the foot takes no press for 0.4 s once it does something else")
  func otherButton() {
    let settings = IntroductionButton(title: "Open Settings", event: .introduction(.openSystemSettings))
    let looking = PreviewStates.introductionLooking
    let main = PreviewStates.variant(looking) { $0.main = settings }
    let quiet = PreviewStates.variant(looking) { $0.quiet = settings }
    #expect(Self.rests(Self.presses(from: Self.page(looking), to: Self.page(main))))
    #expect(Self.rests(Self.presses(from: Self.page(looking), to: Self.page(quiet))))
  }

  @Test("a second press on Pair can't answer the code, whether it comes at once or after Connecting")
  func pairThenCode() {
    let code = Self.pairing(PreviewStates.compare)
    #expect(Self.rests(Self.presses(from: Self.finding(["studio"]), to: code)))
    #expect(Self.rests(Self.presses(from: Self.pairing(PreviewStates.connecting), to: code)))
  }

  @Test("a row that just came takes no press for 0.4 s, on the Mac as on iOS, nor does one that moved")
  func rowCame() {
    let macs = PreviewStates.introductionFound
    let listed = Self.devices(macs)
    let fewer = Self.devices(PreviewStates.variant(macs) { $0.macs.removeFirst() })
    #expect(Self.rests(Self.presses(from: fewer, to: listed)))
    let warned = Self.devices(macs, problem: PreviewStates.cantListen)
    #expect(Self.rests(Self.presses(from: listed, to: warned)))
    #expect(Self.rests(Self.presses(from: warned, to: listed)))
    let noticed = Self.devices(PreviewStates.variant(macs) { $0.notice = PreviewStates.introductionCantLook.notice })
    #expect(Self.rests(Self.presses(from: listed, to: noticed)))
    let cards = PreviewStates.introductionFindings.prefix(4)
      .map { Self.finding($0.state.rows) }
    #expect(Self.rests(Self.presses(from: cards[1], to: cards[2])))
    #expect(Self.rests(Self.presses(from: cards[2], to: cards[3])))
    #expect(Self.rests(Self.presses(from: Self.finding(["air", "studio"]), to: Self.finding(["studio", "air"]))))
  }

  @Test("nothing takes a press before the ring has opened, and then only once it has been seen for 0.4 s")
  func underTheRing() {
    let covered = Ground(frame: PreviewStates.introductionWelcome, rows: [], hasOpened: false)
    var presses = IntroductionPresses()
    #expect(!presses.count(at: Self.start))
    presses.land(on: covered, at: Self.start)
    #expect(!presses.count(at: Self.start + .seconds(5)))
    presses.land(on: Self.hello, at: Self.start + .seconds(5))
    #expect(Self.rests(presses))
  }

  @Test("new words on a page, over the same buttons and rows, leave a press counting")
  func newWords() {
    let words = PreviewStates.variant(PreviewStates.introductionLooking) { $0.title = "No Mac yet" }
    let presses = Self.presses(from: Self.finding(["studio"]), to: Self.page(words, rows: ["studio"]))
    #expect(presses.count(at: Self.start + .seconds(5)))
  }
}
