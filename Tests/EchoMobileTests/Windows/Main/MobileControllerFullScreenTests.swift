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
    #expect(!controller.fullScreen.isOut)
    stage.pane.events.touched()
    controller.triedWatched()
    #expect(controller.fullScreen.isOut)
    stage.pane.events.touched()
    #expect(controller.fullScreen.isOut)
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

  @Test("a tap on the handle or a finger slid in brings both sides, and says the person knows how it works")
  func brings() async throws {
    let (controller, stage, _, close) = try await MobileController.controllingStudio(clock: ManualClock())
    defer { close() }
    let sides = { [controller.state.fullScreen?.leading?.isOut, controller.state.fullScreen?.trailing?.isOut] }
    controller.preferences.fullScreen.taught = true
    controller.send(.main(.toggleFullScreen))
    for bring in [{ controller.send(.fullScreen(.brought)) }, { stage.pane.events.slid(true) }] {
      stage.pane.events.slid(false)
      #expect(sides() == [false, false])
      bring()
      #expect(sides() == [true, true])
    }
    controller.answer(FullScreenEvent.teachAgain)
    #expect(!controller.preferences.fullScreen.taught)
    controller.send(.fullScreen(.brought))
    #expect(controller.preferences.fullScreen.taught)
  }

  @Test("in full screen Customize Keys opens on its sides, whose change leaves the row and shows there alone")
  func customizes() async throws {
    let (controller, _, _, close) = try await MobileController.controllingStudio(clock: ManualClock())
    defer { close() }
    controller.send(.main(.toggleFullScreen))
    controller.send(.customizeKeys)
    #expect(controller.state.settings?.path == [.section(.fullScreen), .customizeKeys(.sides)])
    controller.send(.keyEditor(.move(.command, to: .left, before: nil), .sides))
    controller.send(.closeSettings)
    #expect(controller.state.keys?.right == [.command, .more, .arrows, .keyboard])
    controller.send(.main(.toggleFullScreen))
    #expect(controller.state.keys?.right == [.more, .arrows, .keyboard])
    #expect(controller.state.keys?.middle.contains(.command) == true)
  }

  @Test("the favorites' Add in full screen, and Customize Keys while the keyboard has the row, open the row's page")
  func customizesRow() async throws {
    let (controller, _, _, close) = try await MobileController.controllingStudio(clock: ManualClock())
    defer { close() }
    controller.send(.main(.toggleFullScreen))
    controller.send(.keys(.activate(.customize)))
    #expect(controller.state.settings?.path == MobileSettingsSession.customizeKeys(.row))
    controller.fullScreen.types(true)
    controller.send(.customizeKeys)
    #expect(controller.state.settings?.path == MobileSettingsSession.customizeKeys(.row))
  }
}
