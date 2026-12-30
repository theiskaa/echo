import CoreGraphics
import EchoFront
import EchoUI
import EchoWire

/// The card of the Mac's windows: its button, what it draws from, and a window chosen on it.
extension MobileController {
  /// Whether the card is open.
  var showsWindows: Bool {
    stage?.pane.input.row.windows == true
  }

  /// The button that opens it, while the Mac visited lets this device control it, watching or controlling, so taking
  /// control moves nothing in the bar; nil otherwise, when the bar has the display's button in its place.
  var windowsButton: WindowsButtonState? {
    guard let stage, let chrome = stage.visit.shown?.chrome, chrome.canControl else {
      return nil
    }
    return WindowsButtonState(
      title: WindowCardWords.title,
      isOpen: showsWindows,
      isEnabled: !chrome.dimmed && !stage.talk.isOn
    )
  }

  /// Whether the person's keys row has the Windows key in reach, so the bar has no button for the card and the ⋯ menu
  /// has it instead. By their choice of keys and of when the row shows, never by what shows now, so taking control
  /// moves nothing in the bar.
  var rowHoldsWindows: Bool {
    let row = preferences.keyRow.row
    let holds = row.left.contains(.windows) || row.middle.contains(.windows)
    return holds && preferences.showKeys.shows(helping: !hardwareKeyboard)
  }

  /// The card, while it is open.
  var windowCard: WindowCardState? {
    guard showsWindows, let visit, let chrome = visit.shown?.chrome else {
      return nil
    }
    return WindowCardPresenter.state(
      visit.named,
      chrome: chrome,
      look: preferences.windowCard.look,
      zooms: preferences.windowCard.zooms
    )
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

  /// A window was chosen on the card, which closes with it: it comes to the front on the Mac, and the picture goes to
  /// its display and, where the person has it so, zooms to it.
  ///
  /// - Parameter id: Its id there.
  func open(window id: UInt32) {
    guard let visit, let window = visit.named.windows.first(where: { $0.id == id }) else {
      return
    }
    // By the newest ask, as each opens one thing alone, and the Mac opens a window by its id whichever ask named it.
    let thing = MacThing(kind: .window(display: window.display), ask: visit.named.ask, number: id)
    guard open(thing, called: window.title), preferences.windowCard.zooms else {
      return
    }
    stage?.pane.show(window: window.place.shares, on: window.display)
  }
}
