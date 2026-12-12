@testable import EchoApp

extension PaneWindow {
  /// No window: a pane a test keeps off the screen.
  static let none = PaneWindow(
    window: { nil },
    cardMoved: {},
    reshaped: { _ in },
    ended: {},
    controlChanged: {}
  )
}
