import CoreGraphics
import EchoWire

/// The focused window and caret of the app in front, told on each change while it follows a display: observing only
/// the app in front, and only while following. An app that refuses observers, as Chromium's do unless their whole
/// accessibility tree is switched on, which Echo never does, is told as nothing known.
@MainActor
final class FocusWatch {
  private let source: FocusSource
  private let report: @Sendable (Focus) -> Void
  // The display followed, in global points.
  private var display: CGRect?
  private var app: pid_t?
  private var stopFronts: (() -> Void)?
  private var stopApp: (() -> Void)?

  /// Creates a watch, not yet following.
  ///
  /// - Parameters:
  ///   - source: Where the app in front and its focus are read.
  ///   - report: Called with each focus.
  init(source: FocusSource, report: @escaping @Sendable (Focus) -> Void) {
    self.source = source
    self.report = report
  }

  /// Follows the focus on a display, telling it at once, or stops.
  ///
  /// - Parameter display: The display's bounds in global points; nil stops.
  func follow(_ display: CGRect?) {
    self.display = display
    guard display != nil else {
      stop()
      return
    }
    if stopFronts == nil {
      stopFronts = source.fronts { [weak self] in self?.frontChanged() }
      frontChanged()
    } else {
      tell()
    }
  }

  /// Stops observing anything.
  func stop() {
    stopFronts?()
    stopFronts = nil
    stopApp?()
    stopApp = nil
    app = nil
  }

  private func frontChanged() {
    stopApp?()
    app = source.front()
    stopApp = app.flatMap { source.observe($0) { [weak self] in self?.tell() } }
    tell()
  }

  private func tell() {
    guard let display else {
      return
    }
    guard let app, stopApp != nil else {
      report(Focus(window: nil, caret: nil))
      return
    }
    let rects = source.rects(app)
    report(
      Focus(
        window: rects.window.flatMap { Region(covering: $0, on: display) },
        caret: rects.caret.flatMap { Region(covering: $0, on: display) }
      )
    )
  }
}
