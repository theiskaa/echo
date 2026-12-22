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

  @Test("connecting is orange, offers Cancel under its words, and after its patience says it is still connecting")
  func connecting() {
    #expect(ChromeFacts.chrome(.connecting) { $0.connectingShown = false }.message == nil)
    let shown = ChromeFacts.chrome(.connecting)
    #expect(shown.message?.title == ViewerWords.connecting("work"))
    #expect(shown.message?.isBusy == true)
    #expect(shown.message?.secondary == ViewerAction(title: ViewerWords.cancel, event: .leave))
    #expect(shown.dot == .waiting)
    #expect(shown.trailing == nil)
    #expect(!shown.hasPicture)
    let still = ChromeFacts.chrome(.connecting) { $0.stillWaiting = true }.message
    #expect(still?.title == ViewerWords.stillConnecting("work"))
    #expect(still?.body == ViewerWords.awakeAndOnline("work"))
    let firstFrame = ChromeFacts.chrome(.connected(.sample(drawn: false))) { $0.stillWaiting = true }
    #expect(firstFrame.message?.title == ViewerWords.stillConnecting("work"))
    #expect(firstFrame.dot == .waiting)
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

  @Test("the code check shows the code grouped, under This Mac shows, with They Don't Match beside They Match")
  func compare() {
    let state = ChromeFacts.chrome(.waiting(SampleCode.code, matched: false))
    let message = state.message
    #expect(message?.device == nil)
    #expect(message?.code == "599 397")
    #expect(message?.codeLabel == ViewerWords.thisMacShows)
    #expect(message?.secondary == ViewerAction(title: ViewerWords.theyDontMatch, event: .codesDiffer))
    #expect(message?.action == ViewerAction(title: ViewerWords.codesMatch, event: .codesMatch, isDefault: true))
    #expect(state.dot == .waiting)
    #expect(state.trailing == ViewerWords.cancel)
  }

  @Test("pairing names the other Mac as it names itself, while the header keeps the name chosen here")
  func pairingNamesTheMacsOwn() {
    let state = ChromeFacts.chrome(.waiting(SampleCode.code, matched: false), named: "Desk")
    #expect(state.name == "Desk")
    #expect(state.message?.title == ViewerWords.checkCode("work", here: .mac))
  }

  @Test("once the codes match the window waits for Allow with the code on its waiting line")
  func matched() {
    let message = ChromeFacts.chrome(.waiting(SampleCode.code, matched: true)).message
    #expect(message?.title == ViewerWords.waitingTitle("work"))
    #expect(message?.device == ChromeFacts.there)
    #expect(message?.badge == ViewerBadge(symbol: ViewerFigure.matched, tone: .waiting))
    #expect(message?.waiting == ViewerWords.codeMatched("599 397"))
    #expect(message?.action == nil)
    #expect(message?.secondary == nil)
  }

  @Test("on an iPhone the wait for Allow is titled with what to do, under a state of one word")
  func matchedOnAPhone() {
    let state = ChromeFacts.chrome(.waiting(SampleCode.code, matched: true), here: .iPhone)
    #expect(state.status == ViewerWords.waitingShort)
    #expect(state.message?.title == ViewerWords.allowTitle("work", here: .iPhone))
    #expect(state.message?.body == ViewerWords.allowBody("work", here: .iPhone))
    #expect(state.message?.waiting == ViewerWords.codeMatched("599 397"))
  }

  @Test("after a scan the window waits for Allow with no code to name, and nothing to compare")
  func scanned() {
    let message = ChromeFacts.chrome(.waiting(nil, matched: true)).message
    #expect(message?.title == ViewerWords.waitingTitle("work"))
    #expect(message?.body == ViewerWords.clickAllowThere("work"))
    #expect(message?.badge == ViewerBadge(symbol: ViewerFigure.matched, tone: .waiting))
    #expect(message?.waiting == nil)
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
    #expect(state.displays == ["Built-in Retina Display", "Studio"])
    #expect(state.shownDisplayName == "Studio")
    #expect(state.displayMenu == "Display")
    #expect(state.displayIDs == [DisplayInfo.builtIn.id, studio.id])
    var unnamed = two
    unnamed.displays[1].name = ""
    #expect(ChromeFacts.chrome(.connected(unnamed)).displays == ["Built-in Retina Display", ViewerWords.display(2)])
  }
}
