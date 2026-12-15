@testable import EchoApp

extension PaneEvents {
  /// Nobody to tell: a pane whose visits no test runs.
  static let none = PaneEvents(
    resized: { _ in },
    event: { _ in },
    keepScale: { _ in },
    dragging: { _ in false },
    dragEnded: {},
    dropped: { _, _, _ in },
    watchingInput: {}
  )
}
