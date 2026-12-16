import EchoUI
import EchoViewer
import Testing

@testable import EchoFront

struct HomeLiveTests {
  // The card in sight in an active scene, nothing over the home, the visit showing a live picture.
  private let wanted = HomeLive(cardInSight: true, sceneActive: true, covered: false, picture: .live, saving: false)

  // What an iPad's window draws around a visit in `phase`, its reconnecting wait not yet long enough to show.
  private func chrome(_ phase: VisitPhase) -> ViewerChromeState {
    ChromeFacts.chrome(phase, here: .iPad) { $0.reconnectingShown = false }
  }

  @Test("a still is wanted while the card is in sight with a picture to show")
  func wantedInSight() {
    #expect(wanted.still == .fresh(every: HomeLive.beat))
  }

  @Test("none while the card is out of sight")
  func outOfSight() {
    var live = wanted
    live.cardInSight = false
    #expect(live.still == .held)
  }

  @Test("none while Settings or another sheet covers the home")
  func underSheet() {
    var live = wanted
    live.covered = true
    #expect(live.still == .held)
  }

  @Test("none while the scene is not active")
  func sceneNotActive() {
    var live = wanted
    live.sceneActive = false
    #expect(live.still == .held)
  }

  @Test("none before the visit's first picture, nor while a message stands in its place")
  func noPicture() {
    var live = wanted
    live.picture = nil
    #expect(live.still == .gone)
    #expect(HomeLive().still == .gone)
    #expect(HomeLive.picture(chrome(.connected(.sample(drawn: false)))) == nil)
    var locked = Watching.sample()
    locked.locked = true
    let chrome = chrome(.connected(locked))
    #expect(chrome.message != nil)
    #expect(HomeLive.picture(chrome) == nil)
  }

  @Test("while the visit reconnects none is made and the last one stays")
  func reconnecting() {
    #expect(HomeLive.picture(chrome(.connected(.sample()))) == .live)
    #expect(HomeLive.picture(chrome(.reconnecting(.sample()))) == .paused)
    var live = wanted
    live.picture = .paused
    #expect(live.still == .held)
  }

  @Test("stills come three times slower while the device saves")
  func slowerWhileSaving() {
    var saving = wanted
    saving.saving = true
    guard case .fresh(let usual) = wanted.still, case .fresh(let slower) = saving.still else {
      Issue.record("a still is wanted both ways")
      return
    }
    #expect(slower == usual * 3)
  }

  @Test("a still comes no more than once a second, so a visit's pictures are not slowed for the card")
  func beat() {
    guard case .fresh(let every) = wanted.still else {
      Issue.record("a still is wanted")
      return
    }
    #expect(every >= .seconds(1))
  }

  @Test("a visit has a picture for a still only once the Mac let it in and until it ends")
  func visitLetIn() {
    let visit = { (letIn: Bool, ended: Bool) in
      VisitShown(
        address: "work",
        choiceID: "work",
        serial: 1,
        chrome: chrome(.connected(.sample())),
        letIn: letIn,
        ended: ended,
        onStage: true,
        pulse: 0
      )
    }
    #expect(HomeLive.picture(of: visit(true, false)) == .live)
    #expect(HomeLive.picture(of: visit(false, false)) == nil)
    #expect(HomeLive.picture(of: visit(true, true)) == nil)
    #expect(HomeLive.picture(of: nil) == nil)
  }
}
