import CoreGraphics
import EchoFront
import EchoUI
import EchoWire

/// The card of the Mac's windows: what the Mac is asked for while it is open, and a window chosen on it.
extension MobileController {
  /// Whether the card is open.
  var showsWindows: Bool {
    keys?.showsWindows ?? false
  }

  /// Does what the person did with the card, or with the button that opens it, which puts away the list of Macs over
  /// the picture, as the card stands on the keys row under it.
  ///
  /// - Parameter event: What they did.
  func answer(_ event: WindowCardEvent) {
    switch event {
    case .toggle:
      uncover()
      stage?.toggleWindows()
    case .look(let look):
      preferences.windowCard.look = look
    case .zooms(let zooms):
      preferences.windowCard.zooms = zooms
    case .open(let window):
      open(window: window)
    case .display(let display):
      send(.keys(.windows(.close)))
      send(.main(.viewer(.showDisplay(display))))
    case .close, .sees, .loses:
      stage?.keys(.windows(event))
    }
  }

  /// Has the Mac asked for what is open here: the command palette before the card, which closes as it opens.
  func tellNamed() {
    visit?.wantNamed(palette.isOpen ? .palette : showsWindows ? .windows : nil)
  }

  /// The window behind the front one opens as one chosen on the card does, once the Mac named it for Last Window.
  func openLast() {
    if let window = visit?.takeLast() {
      open(window: window.id)
    }
  }

  /// A window was chosen on the card, which closes with it: it comes to the front on the Mac.
  ///
  /// - Parameter id: Its id there.
  func open(window id: UInt32) {
    guard let named = visit?.named, let window = named.windows.first(where: { $0.id == id }) else {
      return
    }
    // By the newest ask, as each opens one thing alone, and the Mac opens a window by its id whichever ask named it.
    open(MacThing(kind: .window(display: window.display), ask: named.ask, number: id), called: window.title)
  }

  /// The picture goes to a window that was opened, or stays as it is, as the person has it.
  ///
  /// - Parameter id: Its id on the Mac.
  func goToWindow(_ id: UInt32) {
    guard let pane = stage?.pane else {
      return
    }
    if preferences.windowCard.zooms, let window = visit?.named.windows.first(where: { $0.id == id }) {
      pane.show(window: id, listed: window.place.shares, on: window.display)
    } else {
      pane.staysForWindow()
    }
  }
}
