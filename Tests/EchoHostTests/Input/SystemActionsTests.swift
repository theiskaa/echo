import Carbon.HIToolbox
import EchoWire
import Foundation
import Testing

@testable import EchoHost

struct SystemActionsTests {
  private static func post(_ code: Int, _ modifiers: Modifiers, judged: Bool) -> SystemActions.Route {
    .post(SystemShortcut(code: UInt16(code), modifiers: modifiers), judged: judged)
  }

  @Test(
    "each action goes as Apple's own shortcut, the arrows without fn and unchecked, Apps opened rather than typed"
  )
  func routes() {
    let routes: [SystemAction: SystemActions.Route] = [
      .missionControl: Self.post(kVK_UpArrow, .control, judged: false),
      .appWindows: Self.post(kVK_DownArrow, .control, judged: false),
      .desktopRight: Self.post(kVK_RightArrow, .control, judged: false),
      .desktopLeft: Self.post(kVK_LeftArrow, .control, judged: false),
      .showDesktop: Self.post(kVK_F11, .function, judged: true),
      .apps: .open(URL(filePath: "/System/Applications/Apps.app")),
      .notificationCenter: Self.post(kVK_ANSI_N, .function, judged: true),
      .lookUp: Self.post(kVK_ANSI_D, [.control, .command], judged: true),
    ]
    for action in SystemAction.allCases {
      #expect(SystemActions.route(action) == routes[action])
    }
  }

  @Test("only what acts on the display macOS takes as active moves the pointer onto the display shown first")
  func followsPointer() {
    let moving = SystemAction.allCases.filter(SystemActions.followsPointer)
    #expect(moving == [.missionControl, .appWindows, .desktopRight, .desktopLeft, .showDesktop])
  }
}
