@testable import EchoMac

extension PaneEvents {
  /// Nobody to tell: a pane whose visits no test runs, where nothing keeps a zoom and no display is on its way.
  static let none = PaneEvents(
    resized: { _ in },
    event: { _ in },
    keepScale: { _ in },
    dragging: { _ in false },
    dragEnded: {},
    dropped: { _, _, _ in },
    watchingInput: {},
    zoomed: { _ in },
    keptZoom: { _ in nil },
    keepZoom: { _, _ in },
    noPicture: {},
    focusWanted: { _ in },
    placesInput: { true },
    startedAsked: { true },
    openPalette: {}
  )
}
