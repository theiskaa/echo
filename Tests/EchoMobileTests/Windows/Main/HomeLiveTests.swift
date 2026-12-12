import EchoFront
import EchoUI
import EchoViewer
import Testing

@testable import EchoMobile

struct HomeLiveTests {
  // The card in sight in an active scene, nothing over the home, the visit showing a live picture.
  private let wanted = HomeLive(cardInSight: true, sceneActive: true, covered: false, picture: .live, saving: false)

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
    var connecting = Watching(name: "Studio")
    connecting.pictureShown = false
    #expect(HomeLive.picture(VisitShown.studio(.connected(connecting), choiceID: "studio").chrome) == nil)
    var locked = Watching.studio
    locked.locked = true
    let chrome = VisitShown.studio(.connected(locked), choiceID: "studio").chrome
    #expect(chrome.message != nil)
    #expect(HomeLive.picture(chrome) == nil)
  }

  @Test("while the visit reconnects none is made and the last one stays")
  func reconnecting() {
    #expect(HomeLive.picture(VisitShown.studio(.connected(.studio), choiceID: "studio").chrome) == .live)
    #expect(HomeLive.picture(VisitShown.studio(.reconnecting(.studio), choiceID: "studio").chrome) == .paused)
    var live = wanted
    live.picture = .paused
    #expect(live.still == .held)
  }

  @Test("stills come three times slower while the device saves")
  func slowerWhileSaving() {
    var live = wanted
    live.saving = true
    #expect(live.still == .fresh(every: HomeLive.beat * 3))
  }

  @Test("a still comes about once a second")
  func beat() {
    #expect(HomeLive.beat == .seconds(1))
  }
}
