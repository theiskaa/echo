import EchoTestClock
import EchoTestSupport
import Testing

@testable import EchoMobile
@testable import EchoUI

/// Full screen over a whole window, controlling Studio.
@MainActor
@Suite(.timeLimit(.minutes(1)))
struct MobileControllerFullScreenTests {
  @Test("a tap as full screen begins puts the sides away, and the next at a Mac only watched may bring them again")
  func greetingTapped() async throws {
    let (controller, stage, _, close) = try await MobileController.controllingStudio(clock: ManualClock())
    defer { close() }
    controller.preferences.fullScreen.taught = true
    controller.preferences.fullScreen.goes = .slide
    controller.send(.main(.toggleFullScreen))
    stage.pane.events.touched()
    controller.triedWatched()
    #expect(controller.fullScreen.out.isEmpty)
    stage.pane.events.touched()
    controller.triedWatched()
    #expect(!controller.fullScreen.out.isEmpty)
    stage.pane.events.touched()
    #expect(!controller.fullScreen.out.isEmpty)
  }

  @Test("a Mac disconnected in full screen leaves it")
  func fullScreenEnds() async throws {
    let (controller, _, _, close) = try await MobileController.controllingStudio(clock: ManualClock())
    defer { close() }
    controller.send(.main(.toggleFullScreen))
    #expect(controller.fullScreen.isOn && controller.state.fullScreen?.note != nil)
    controller.send(.main(.viewer(.leave)))
    await untilObserved { !controller.fullScreen.isOn }
    #expect(controller.state.fullScreen == nil)
  }

  @Test("how it works is said until it is read, and again while controlling where a side does what never shows there")
  func taught() async throws {
    let (controller, stage, _, close) = try await MobileController.controllingStudio(clock: ManualClock())
    defer { close() }
    controller.send(.main(.viewer(.watch)))
    await untilObserved { !stage.pane.input.controlling }
    for brings in [FullScreenBrings.keyboard, .keys] {
      controller.preferences.fullScreen.set(brings, at: .leading)
      controller.preferences.fullScreen.taught = false
      controller.answer(FullScreenEvent.understood)
      #expect(controller.preferences.fullScreen.taught == (brings == .keys))
    }
  }
}
