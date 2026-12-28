import EchoLink
import EchoModel
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

@MainActor
struct ViewerPresenterTests {
  @Test("the picture is named for VoiceOver by its Mac, and the menu the controls fold into as the menu bar's is")
  func names() {
    let shown = ChromeFacts.chrome(.connected(.sample()))
    #expect(shown.screenLabel == ViewerWords.screen(of: shown.name))
    #expect(shown.controlsMenu == MenuBarWords.view)
  }

  @Test("connecting is orange, and after its patience says it is still connecting")
  func connecting() {
    #expect(ChromeFacts.chrome(.connecting) { $0.connectingShown = false }.message == nil)
    let shown = ChromeFacts.chrome(.connecting)
    #expect(shown.message?.title == ViewerWords.connecting("work"))
    #expect(shown.message?.isBusy == true)
    #expect(shown.dot == .waiting)
    #expect(!shown.hasPicture)
    let still = ChromeFacts.chrome(.connecting) { $0.stillWaiting = true }.message
    #expect(still?.title == ViewerWords.stillConnecting("work"))
    #expect(still?.body == ViewerWords.awakeAndOnline("work"))
    let firstFrame = ChromeFacts.chrome(.connected(.sample(drawn: false))) { $0.stillWaiting = true }
    #expect(firstFrame.message?.title == ViewerWords.stillConnecting("work"))
    #expect(firstFrame.dot == .waiting)
  }

  @Test("until the Mac lets this one in, Cancel in the header is the one way out, from the first moment to the last")
  func cancelKeepsItsPlace() {
    let first = ChromeFacts.chrome(.connecting) { $0.connectingShown = false }
    let shown = [
      first, ChromeFacts.chrome(.connecting), ChromeFacts.chrome(.waiting(SampleCode.code, matched: false)),
      ChromeFacts.chrome(.waiting(SampleCode.code, matched: true)),
    ]
    #expect(shown.map(\.trailing) == Array(repeating: ViewerWords.cancel, count: shown.count))
    let actions = shown.flatMap { [$0.message?.secondary?.event, $0.message?.action?.event] }
    #expect(!actions.contains(.leave))
  }

  @Test("once the Mac let this one in, Disconnect in the header is the way out while its picture is still to come")
  func disconnectWhileInWithoutPicture() {
    let paused = ViewerPresenter.shown(.connected(.sample(display: false)), paused: Watching.sample(display: false))
    for phase in [.connected(.sample(display: false)), paused] {
      let state = ChromeFacts.chrome(phase)
      #expect(!state.hasPicture)
      #expect(state.trailing == ViewerWords.disconnect)
      #expect(state.message?.isBusy == true)
      #expect(state.message?.secondary == nil)
    }
  }

  @Test("the code check shows the code grouped, with They Don't Match beside They Match")
  func compare() {
    let state = ChromeFacts.chrome(.waiting(SampleCode.code, matched: false))
    let message = state.message
    #expect(message?.device == nil)
    #expect(message?.code == "599 397")
    #expect(message?.secondary == ViewerAction(title: ViewerWords.theyDontMatch, event: .codesDiffer))
    #expect(message?.action == ViewerAction(title: ViewerWords.codesMatch, event: .codesMatch, isDefault: true))
    #expect(state.dot == .waiting)
  }

  @Test("on an iPad and an iPhone the code to compare stands under the other Mac's picture")
  func compareDrawsTheMac() {
    for here in [Here.iPad, .iPhone] {
      let state = ChromeFacts.chrome(.waiting(SampleCode.code, matched: false), here: here)
      #expect(state.message?.device != nil)
    }
  }

  @Test("pairing names the other Mac as it names itself, while the header keeps the name chosen here")
  func pairingNamesTheMacsOwn() {
    let state = ChromeFacts.chrome(.waiting(SampleCode.code, matched: false), named: "Desk")
    #expect(state.name == "Desk")
    #expect(state.message?.title == ViewerWords.checkCode("work"))
  }

  @Test("once the codes match the window waits for Allow, and says the code matched as something done")
  func matched() {
    let message = ChromeFacts.chrome(.waiting(SampleCode.code, matched: true)).message
    #expect(message?.title == ViewerWords.waitingTitle("work"))
    #expect(message?.device == ChromeFacts.there)
    #expect(message?.badge == nil)
    #expect(message?.done == ViewerWords.codeMatched("599 397"))
    #expect(message?.waiting == nil)
    #expect(message?.action == nil)
    #expect(message?.secondary == nil)
  }

  @Test("on an iPhone the wait for Allow is titled with what to do, under a state of one word")
  func matchedOnAPhone() {
    let state = ChromeFacts.chrome(.waiting(SampleCode.code, matched: true), here: .iPhone)
    #expect(state.status == ViewerWords.waitingShort)
    #expect(state.message?.title == ViewerWords.allowTitle("work", here: .iPhone))
    #expect(state.message?.body == ViewerWords.allowBody("work", here: .iPhone))
    #expect(state.message?.done == ViewerWords.codeMatched("599 397"))
  }

  @Test("after a scan the window waits for Allow with no code to name, and nothing to compare")
  func scanned() {
    let message = ChromeFacts.chrome(.waiting(nil, matched: true)).message
    #expect(message?.title == ViewerWords.waitingTitle("work"))
    #expect(message?.body == ViewerWords.clickAllowThere("work"))
    #expect(message?.done == nil)
    #expect(message?.code == nil)
    #expect(message?.action == nil)
    #expect(message?.secondary == nil)
  }

  @Test("until the first frame is drawn the page stays, or Connecting shows once connecting has taken a moment")
  func heldUntilDrawn() {
    let quick = ChromeFacts.chrome(.connected(.sample(drawn: false))) { $0.connectingShown = false }
    #expect(!quick.hasPicture)
    #expect(quick.message == nil)
    let slow = ChromeFacts.chrome(.connected(.sample(drawn: false))) { $0.connectingShown = true }
    #expect(!slow.hasPicture)
    #expect(slow.message?.title == ViewerWords.connecting("work"))
    #expect(ChromeFacts.chrome(.connected(.sample())).hasPicture)
  }

  @Test("until a reconnect draws, its paused picture shows, unless its own can't come, is locked or its lid is shut")
  func shownWhileReconnecting() {
    let paused = Watching.sample()
    let fresh = Watching.sample(drawn: false)
    #expect(ViewerPresenter.shown(.connected(fresh), paused: paused) == .reconnecting(paused))
    #expect(ViewerPresenter.shown(.connected(fresh), paused: nil) == .connected(fresh))
    #expect(ViewerPresenter.shown(.connected(.sample()), paused: paused) == .connected(.sample()))
    var broken = fresh
    broken.couldntDecode()
    #expect(ViewerPresenter.shown(.connected(broken), paused: paused) == .connected(broken))
    let stopped = Watching.sample(.pictureFailed, drawn: false)
    #expect(ViewerPresenter.shown(.connected(stopped), paused: paused) == .connected(stopped))
    var locked = fresh
    locked.locked = true
    #expect(ViewerPresenter.shown(.connected(locked), paused: paused) == .connected(locked))
    var shut = fresh
    shut.lidClosed = true
    #expect(ViewerPresenter.shown(.connected(shut), paused: paused) == .connected(shut))
  }

  @Test("the stats' item in the folded controls' menu says what choosing it does")
  func statsItem() {
    var facts = ChromeFacts.sample(.connected(.sample()))
    facts.showsStats = false
    #expect(ViewerPresenter.chrome(facts).statsItem == "Show Stats")
    facts.showsStats = true
    #expect(ViewerPresenter.chrome(facts).statsItem == "Hide Stats")
  }

  @Test("the display menu shows only for a Mac with more than one display, with the shown one picked")
  func displayMenu() throws {
    var one = Watching.sample()
    one.displays = [.builtIn]
    #expect(ChromeFacts.chrome(.connected(one)).displays.isEmpty)
    let studio = DisplayInfo.retina(id: 2, name: "Studio", width: 2560, height: 1440)
    var two = Watching.sample()
    two.displays = [.builtIn, studio]
    two.display = studio
    let state = ChromeFacts.chrome(.connected(two))
    #expect(state.displays.map(\.name) == ["Built-in Retina Display", "Studio"])
    #expect(state.shownDisplayName == "Studio")
    #expect(state.displayMenu == "Display")
    #expect(state.displays.map(\.id) == [DisplayInfo.builtIn.id, studio.id])
    #expect(state.shownDisplay == studio.id)
    var unnamed = two
    unnamed.displays[1].name = ""
    #expect(Self.names(unnamed) == ["Built-in Retina Display", ViewerWords.display(2)])
  }

  @Test("Always Open on This Display is ticked only while the shown display is the one the Mac opens on")
  func opensOnShown() {
    let studio = DisplayInfo.retina(id: 2, name: "Studio", width: 2560, height: 1440)
    var watching = Watching.sample()
    watching.displays = [.builtIn, studio]
    watching.display = studio
    var facts = ChromeFacts.sample(.connected(watching))
    for (kept, ticked) in [(nil, false), (DisplayInfo.builtIn, false), (studio, true)] {
      facts.keptDisplay = kept.map(KeptDisplay.init)
      #expect(ViewerPresenter.chrome(facts).opensOnShown == ticked)
    }
  }

  @Test("displays that share a name keep their numbers whichever is the main one, and take no other display's name")
  func sameNames() {
    var watching = Watching.sample()
    let studios = [2, 3].map { DisplayInfo.retina(id: $0, name: "Studio Display", width: 2560, height: 1440) }
    watching.displays = [studios[0], .builtIn, studios[1]]
    watching.display = studios[1]
    let state = ChromeFacts.chrome(.connected(watching))
    #expect(state.displays.map(\.name) == ["Studio Display 1", "Built-in Retina Display", "Studio Display 2"])
    #expect(state.shownDisplayName == "Studio Display 2")
    watching.displays = [studios[1], .builtIn, studios[0]]
    #expect(Self.names(watching) == ["Studio Display 2", "Built-in Retina Display", "Studio Display 1"])
    watching.displays[1].name = "Studio Display 1"
    #expect(Self.names(watching) == ["Studio Display 3", "Studio Display 1", "Studio Display 2"])
  }

  // The displays to choose from, by name.
  private static func names(_ watching: Watching) -> [String] {
    let displays = ChromeFacts.chrome(.connected(watching)).displays
    return displays.map(\.name)
  }
}
