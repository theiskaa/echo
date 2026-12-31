import EchoFront
import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoViewer
import EchoWire
import Testing

@testable import EchoMobile

/// The person talking to type over a whole window, controlling Studio with speech the test makes up.
@MainActor
@Suite(.timeLimit(.minutes(1)))
struct MobileControllerTalkTests {
  private let clock = ManualClock()
  private let speech = HeardSpeech()

  // Studio paired, visited and controlled, its picture drawn; with sound too when it keeps files, as a Mac whose Echo
  // can send it does.
  private func controlling(
    keeps: Bool = false
  ) async throws -> (MobileController, StageController, @Sendable () -> Void) {
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: .sample("Studio"), mayConnectHere: false)
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: studio.key)
    let identity = Identity.sample("iPad")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    try await store.remember(studio)
    let controller = MobileController(
      device: .success(ThisDevice(identity: identity, store: store)),
      kind: .iPad,
      search: MacSearch(
        nearby: Nearby { NearbyLook(macs: [], browse: .underWay(after: .zero)) },
        tailnet: Tailnet(macs: { [] }),
        ask: { _, _, _ in .noAnswer }
      ),
      preferences: .introduced(.inMemory(), kind: .iPad),
      seams: .test(
        clock: clock,
        dial: { _, _, _, _, _ in viewer },
        hardwareKeyboard: false,
        listening: speech.listening
      )
    )
    controller.enter(.active)
    await untilObserved { controller.state.home.everyMac.count == 1 }
    controller.send(.main(.open(id: "Studio.local")))
    try await host.welcome()
    if keeps {
      try await host.welcomeAgain()
      while try await host.control.receive() != .keepsSentFilesWanted(KeepsSentFilesWanted()) {}
      try await host.control.send(.keepsSentFiles(KeepsSentFiles()))
    }
    try await host.startPicture()
    try await host.video.send(.picture())
    host.answer()
    await untilObserved { controller.state.isOnStage }
    let stage = try #require(controller.stage)
    stage.pane.input.keyChanged(true, for: stage)
    controller.send(.toggleControl)
    await untilObserved { stage.pane.input.controlling }
    return (controller, stage, close)
  }

  private func listening(_ stage: StageController) async {
    await untilObserved { stage.talk.language != nil }
    speech.hear(.open)
    await untilObserved { stage.talk.state?.hears == true }
  }

  @Test("the row shows what the person says, with Show Keys set to Never too, and goes again as they are done")
  func rowShows() async throws {
    let (controller, stage, close) = try await controlling()
    defer { close() }
    controller.preferences.showKeys = .never
    #expect(controller.state.keys == nil)
    controller.send(.keys(.press(.talk)))
    await listening(stage)
    #expect(controller.state.keys?.talk?.placeholder == "Listening…")
    #expect(controller.state.keys?.isEnabled == true)
    controller.send(.keys(.endTalk(.discard)))
    #expect(controller.state.keys == nil)
  }

  @Test("with Show Keys set to Never, why the person can't talk shows over the row all the same, and Actions offers it")
  func tipShows() async throws {
    let (controller, stage, close) = try await controlling()
    defer { close() }
    controller.preferences.showKeys = .never
    controller.send(.openPalette)
    #expect(controller.shownPalette?.rows.contains { $0.action == .talk } == true)
    controller.send(.palette(.close))
    await untilObserved { stage.pane.input.controlling }
    stage.pane.input.secret = true
    controller.send(.keys(.press(.talk)))
    #expect(controller.state.keys?.tip == TalkPresenter.passwordTip)
    controller.send(.keys(.closeTip))
    #expect(controller.state.keys == nil)
  }

  @Test("the Mac's sound goes quiet while the person talks and comes back after, but not once headphones come out")
  func quietsSound() async throws {
    let (controller, stage, close) = try await controlling(keeps: true)
    defer { close() }
    controller.send(.main(.viewer(.wantSound(true))))
    await untilObserved { stage.visit.shown?.chrome.sound?.look == .starting }
    for takenOut in [false, true] {
      controller.send(.keys(.press(.talk)))
      await listening(stage)
      await untilObserved { stage.visit.shown?.chrome.sound?.look == .muted }
      if takenOut {
        speech.loseOutput()
      }
      controller.send(.keys(.endTalk(.discard)))
      speech.hear(.ended(.finished))
      while stage.quieted != nil {
        await MainActor.turn()
      }
      if takenOut {
        await MainActor.turn()
        #expect(stage.visit.shown?.chrome.sound?.look == .muted)
      } else {
        await untilObserved { stage.visit.shown?.chrome.sound?.look == .starting }
      }
    }
  }

  @Test("Echo leaving the front closes the microphone, and what was said waits in the strip")
  func leavesFront() async throws {
    let (controller, stage, close) = try await controlling()
    defer { close() }
    controller.send(.keys(.press(.talk)))
    await listening(stage)
    speech.hear(.words(settled: "", open: "half a thought"))
    await untilObserved { stage.talk.state?.hasWords == true }
    controller.enter(.inactive)
    #expect(!stage.talk.isOn)
    #expect(stage.pane.input.typed.attempts.map(\.text) == ["half a thought"])
  }

  @Test("in full screen the talk's card stays where the person left it, for the next talk too")
  func fullScreenCard() async throws {
    let (controller, stage, close) = try await controlling()
    defer { close() }
    controller.send(.main(.toggleFullScreen))
    controller.send(.keys(.press(.talk)))
    await listening(stage)
    #expect(controller.state.fullScreen?.talk?.place == TalkPlace())
    let place = TalkPlace(x: 1, y: 0, width: 360, height: 180)
    controller.send(.fullScreen(.talk(place)))
    #expect(controller.state.fullScreen?.talk?.place == place)
    #expect(controller.preferences.fullScreen.talk == place)
  }

  @Test("words said and cut short go to the Mac by Send in the strip, once")
  func sendsKept() async throws {
    let (controller, stage, close) = try await controlling()
    defer { close() }
    controller.send(.keys(.press(.talk)))
    await listening(stage)
    speech.hear(.words(settled: "", open: "half a thought"))
    await untilObserved { stage.talk.state?.hasWords == true }
    controller.enter(.inactive)
    await untilObserved { controller.state.strip?.attempts.count == 1 }
    #expect(controller.state.strip?.attempts.first?.send == nil)
    controller.enter(.active)
    await untilObserved { controller.state.strip?.attempts.first?.send != nil }
    controller.send(.strip(.sendAttempt(0)))
    controller.send(.strip(.sendAttempt(0)))
    #expect(stage.pane.input.typed.attempts.isEmpty)
    #expect(stage.pane.input.words.buffer.tail == "half a thought")
  }
}
