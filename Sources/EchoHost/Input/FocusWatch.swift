import CoreGraphics
import EchoWire

/// The focus of the app in front while it follows a display, observing only that app, and only while following: told
/// on each change, the caret moving as the person types among them, so a zoomed view follows the caret and an
/// on-screen keyboard follows the Mac's text fields. The turn goes up as
/// focus is newly placed: another element or another app, or a click on the element that has focus, never as following
/// starts. An app that didn't answer a read in time isn't looked at again until it is heard from or another comes to
/// the front. A Chromium app in front, which has no fields to read and refuses observers until asked for its whole
/// accessibility tree, is asked for it only while it is followed there, and its tree goes back as it was as it leaves
/// the front or following stops; observing it is tried again at each look, as it builds the tree a moment after it is
/// asked. An app that refuses observers still is told as nothing known. A class, as the workspace's and
/// Accessibility's callbacks reach it from the observers they hold.
@MainActor
final class FocusWatch {
  private let source: FocusSource
  private let report: @Sendable (Focus) -> Void
  // The display followed, in global points.
  private var display: CGRect?
  private var app: pid_t?
  private var stopFronts: (() -> Void)?
  private var stopApp: (() -> Void)?
  private var turn: UInt8 = 0
  // The element focus was last read on.
  private var element: AnyHashable?
  // Whether the app in front didn't answer the last read in time.
  private var timedOut = false
  // Whether a focus was told since following started; the first read only says where things stand.
  private var told = false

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
    // The same bounds again, as each new picture of the display followed reads them, change nothing.
    guard display == nil || display != self.display || stopFronts == nil else {
      return
    }
    self.display = display
    guard display != nil else {
      stop()
      return
    }
    if stopFronts == nil {
      stopFronts = source.fronts { [weak self] app in self?.frontChanged(app) }
    } else {
      tell()
    }
  }

  /// Looks at the focus, a moment after the viewer's input, which may have moved it where no observer hears.
  ///
  /// - Parameter look: What the input was: after a click on the element that has focus, focus is newly placed.
  func look(_ look: FocusLook) {
    guard !timedOut else {
      return
    }
    if app != nil, stopApp == nil {
      observe()
    }
    tell(look: look)
  }

  private func stop() {
    source.asks(nil)
    stopFronts?()
    stopFronts = nil
    stopApp?()
    stopApp = nil
    app = nil
    element = nil
    timedOut = false
    told = false
  }

  private func frontChanged(_ front: pid_t?) {
    app = front
    source.asks(front)
    observe()
    tell(raising: true)
  }

  private func observe() {
    stopApp?()
    stopApp = app.flatMap { source.observe($0) { [weak self] in self?.tell() } }
  }

  // Reads the focus and tells it, but for an app that refuses observers, which is read only when looked at, in case a
  // panel of another app has the keyboard's focus.
  private func tell(raising: Bool = false, look: FocusLook? = nil) {
    guard let display else {
      return
    }
    let observed = app != nil && stopApp != nil
    let read = observed || look != nil ? source.read(app) : nil
    timedOut = read?.timedOut ?? false
    let clickedOn = look?.raises(read?.frame, on: display) ?? false
    if told, raising || clickedOn || read?.element != element {
      turn &+= 1
    }
    element = read?.element
    let focus: Focus
    if let read, read.app != app || observed {
      focus = Focus(
        window: read.window.flatMap { Region(covering: $0, on: display) },
        caret: read.placedCaret.flatMap { Region(covering: $0, on: display) },
        field: read.field,
        turn: turn
      )
    } else {
      focus = Focus(window: nil, caret: nil, turn: turn)
    }
    told = true
    report(focus)
  }
}
