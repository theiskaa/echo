import CoreGraphics
import EchoWire

/// The focus of the app in front while it follows a display, observing only that app, and only while following: told
/// on each change, the caret moving as the person types among them, so a zoomed view follows the caret and an
/// on-screen keyboard follows the Mac's text fields. The turn goes up as
/// focus is newly placed: another element or another app, or a click on the element that has focus, never as following
/// starts. An app that didn't answer a read in time isn't looked at again until it is heard from or another comes to
/// the front. While the viewer wants the focus, rather than only the part of the display it shows, a Chromium app in
/// front, which shows Accessibility no focus and refuses observers until asked for its whole accessibility tree, is
/// asked for it, and its tree goes back as it was as it leaves the front, the viewer no longer wants the focus or
/// following stops. It builds the tree a while after it is asked, so it is observed then, or at a look before. An app
/// that refuses observers still is told as nothing known. A class, as the workspace's and Accessibility's callbacks
/// reach it from the observers they hold.
@MainActor
final class FocusWatch {
  private let source: FocusSource
  private let placed: @Sendable (Bool) -> Void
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
  // Whether the viewer wants the focus, so a Chromium app in front may be asked for its tree.
  private var asking = false
  // The app in front asked for its tree, while it is.
  private var asked: pid_t?

  /// How long after a Chromium app is asked for its tree it is observed: Chromium and Electron build it about two
  /// seconds after they are asked. Tried twice, each this long after the last.
  static let treeWait = Duration.milliseconds(2500)

  /// Creates a watch, not yet following.
  ///
  /// - Parameters:
  ///   - source: Where the app in front and its focus are read.
  ///   - placed: Called with true as focus is newly placed, and as it begins to be followed; with false as it no
  ///     longer is. An app that names no focus is one place, for as long as it stays in front.
  ///   - report: Called with each focus.
  init(
    source: FocusSource,
    placed: @escaping @Sendable (Bool) -> Void,
    report: @escaping @Sendable (Focus) -> Void
  ) {
    self.source = source
    self.placed = placed
    self.report = report
  }

  /// Follows the focus on a display, telling it at once, or stops.
  ///
  /// - Parameters:
  ///   - display: The display's bounds in global points; nil stops.
  ///   - asking: Whether the viewer wants the focus, rather than only the part of the display it shows, so a
  ///     Chromium app in front is asked for its tree.
  func follow(_ display: CGRect?, asking: Bool = false) {
    let askingChanged = asking != self.asking
    self.asking = asking
    // The same bounds again, as each new picture of the display followed reads them, change nothing.
    guard display == nil || display != self.display || stopFronts == nil else {
      if askingChanged {
        askForTree()
      }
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
      if askingChanged {
        askForTree()
      }
    }
  }

  /// Looks at the focus, a moment after the viewer's input, which may have moved it where no observer hears.
  ///
  /// - Parameter look: What the input was: after a click on the element that has focus, focus is newly placed.
  func look(_ look: FocusLook) {
    guard !timedOut else {
      return
    }
    if let app, asked == app, stopApp == nil {
      observe()
    }
    tell(look: look)
  }

  private func stop() {
    asked = nil
    source.asks(nil)
    stopFronts?()
    stopFronts = nil
    stopApp?()
    stopApp = nil
    app = nil
    element = nil
    timedOut = false
    told = false
    placed(false)
  }

  private func frontChanged(_ front: pid_t?) {
    app = front
    asked = nil
    observe()
    tell(raising: true)
    askForTree()
    if let front, stopApp == nil, asked != front {
      observeLater(front)
    }
  }

  // An app busy as it comes to the front may run out the time it has to answer, and is then not observed at all
  // (``FocusSource``): it is tried once more a while after, also where the viewer asks for no tree. One that only
  // refuses answers at once, so asking it again costs little.
  private func observeLater(_ app: pid_t) {
    source.after(Self.treeWait) { [weak self] in
      guard let self, self.app == app, stopApp == nil else {
        return
      }
      observe()
      if stopApp != nil {
        tell()
      }
    }
  }

  // Asks the app in front for its tree while the viewer wants the focus and the app shows none without it, refusing
  // observers or naming no focused element, as one whose tree is on never does; else lets the one asked before go.
  // Once asked, it stays asked while it stays in front and wanted, as it shows its tree then, and is observed once it
  // has built it.
  private func askForTree() {
    guard asking, let app else {
      asked = nil
      source.asks(nil)
      return
    }
    guard asked != app else {
      return
    }
    let bare = stopApp == nil || source.read(app).element == nil
    asked = bare ? app : nil
    source.asks(asked)
    if bare {
      treeComing(app, tries: 2)
    }
  }

  // A while after `app` was asked for its tree, it is observed, unless it already is or is no longer asked.
  private func treeComing(_ app: pid_t, tries: Int) {
    source.after(Self.treeWait) { [weak self] in
      guard let self, self.app == app, asked == app, stopApp == nil else {
        return
      }
      observe()
      if stopApp != nil {
        tell()
      } else if tries > 1 {
        treeComing(app, tries: tries - 1)
      }
    }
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
    if raising || clickedOn || read?.element != element {
      placed(true)
      turn &+= told ? 1 : 0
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
