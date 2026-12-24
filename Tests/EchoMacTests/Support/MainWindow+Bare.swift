import AppKit

@testable import EchoMac

extension MainWindow {
  /// The main window over `main`, never shown, whose updates check nothing and whose moves take no time.
  ///
  /// - Parameter main: Its state and what the person does in it.
  /// - Returns: The window.
  static func bare(_ main: MainController) -> MainWindow {
    let updates = UpdateController(
      configuration: .fixture(source: nil),
      preferences: main.preferences,
      gate: FakeSessions().gate,
      steps: UpdateSteps(
        check: { _ throws(UpdateFailure) in throw .invalid },
        prepare: { _, _, _ throws(UpdateFailure) in throw .invalid },
        install: { _, _, _, _ in },
        othersGone: {},
        recover: { true }
      ),
      quit: {},
      warning: { _ in nil },
      offered: {}
    )
    return MainWindow(
      controller: main,
      pane: main.pane,
      updates: updates,
      splash: false,
      refreshes: ManualRefreshes().seam,
      reduceMotion: { true }
    )
  }
}
