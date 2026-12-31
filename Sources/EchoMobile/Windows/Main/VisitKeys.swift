import EchoFront
import EchoUI

/// The keys over the visit's picture as they show now, read from the stage and the person's choices: the keys row, the
/// strip of typed text over it, the card of the Mac's windows on it with the button that opens it, and the menus' item
/// for Echo's keyboard. What is over the picture is the window's to say.
struct VisitKeys {
  let stage: StageController
  let preferences: MobilePreferences

  /// Whether the keys row helps over the visit's picture now, so When I touch shows it.
  var helps: Bool {
    let input = stage.pane.input
    return KeyRowShown.helps(
      keyboardUp: input.typing || input.typed.shows,
      last: input.lastInput,
      hardwareKeyboard: input.hardwareKeyboard
    )
  }

  /// Whether the keys row shows over the visit's picture now.
  ///
  /// - Parameters:
  ///   - covered: Whether something is over the picture.
  ///   - fullScreen: Whether the Mac is in full screen, whose sides bring the keys only as the person asks.
  /// - Returns: Whether it does.
  func rowShows(covered: Bool, fullScreen: Bool) -> Bool {
    switch shown(rowKeys(fullScreen: fullScreen), covered: covered) {
    case .live, .dimmed: true
    case .hidden, .waiting: false
    }
  }

  /// The keys row, while it shows. The command palette's hold on the input leaves it as it stood: the window draws it
  /// away as the palette comes into sight, on the curve the palette's keyboard comes on, and back as it goes.
  ///
  /// - Parameters:
  ///   - covered: Whether something is over the picture.
  ///   - fullScreen: Whether the Mac is in full screen.
  ///   - held: Whether the command palette holds the picture's input.
  /// - Returns: The row; nil while it doesn't show.
  func row(covered: Bool, fullScreen: Bool, held: Bool) -> KeyRowState? {
    let shown = shown(rowKeys(fullScreen: fullScreen), covered: covered, held: held)
    guard shown == .live || shown == .dimmed else {
      return nil
    }
    let (pane, input) = (stage.pane, stage.pane.input)
    return KeyRowCapPresenter.state(
      input.row,
      choice: preferences.keyRow,
      // With Echo's keyboard up the keys stand on it, as a row.
      at: fullScreen && !input.typing ? .sides : .row,
      // Over a paused picture the person talks on, as they are heard here.
      isEnabled: shown == .live || stage.talk.isOn,
      tip: pane.rowTip,
      middleStart: pane.middleStart,
      nudges: !preferences.keyRowNudged,
      typing: input.typing,
      hardwareKeyboard: input.hardwareKeyboard,
      line: input.typed.line && input.typed.keyboardUp && !input.typed.secret,
      windows: windowCard,
      talk: stage.talk.state
    )
  }

  /// The strip of typed text over the keys row, while it shows: wherever the row would show with Always, so text that
  /// waits stays in sight with Never too.
  ///
  /// - Parameters:
  ///   - covered: Whether something is over the picture.
  ///   - veiled: Whether what is typed is hidden, as from the system's snapshot of the window.
  /// - Returns: The strip; nil while it doesn't show.
  func strip(covered: Bool, veiled: Bool) -> TypingStripState? {
    guard shown(.always, covered: covered) != .hidden else {
      return nil
    }
    let input = stage.pane.input
    var strip = KeyRowPresenter.strip(
      input.typed,
      mac: stage.visit.shown?.chrome.name ?? "",
      sending: input.controlling,
      offersLine: preferences.lineTyping
    )
    strip?.veiled = veiled
    return strip
  }

  /// Show Keyboard or Hide Keyboard, while nothing on the stage brings Echo's keyboard up or puts it away.
  ///
  /// - Parameter covered: Whether something is over the picture.
  /// - Returns: The item's title; nil while it doesn't apply.
  func keyboardItem(covered: Bool) -> String? {
    let input = stage.pane.input
    return WindowItems.keyboard(
      controls: stage.visit.shown?.chrome.chosen == .controlling,
      covered: covered,
      rowShows: preferences.showKeys.shows(helping: helps),
      hardwareKeyboard: input.hardwareKeyboard,
      up: input.keyboardAsked
    )
  }

  /// Whether the card of the Mac's windows is open.
  var showsWindows: Bool {
    stage.pane.input.row.windows
  }

  /// The button that opens the card, while the Mac visited lets this device control it, watching or controlling, so
  /// taking control moves nothing in the bar; nil otherwise, when the bar has the display's button in its place.
  var windowsButton: WindowsButtonState? {
    guard let chrome = stage.visit.shown?.chrome, chrome.canControl else {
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
    return holds && preferences.showKeys.shows(helping: !stage.pane.input.hardwareKeyboard)
  }

  // The card, while it is open.
  private var windowCard: WindowCardState? {
    guard showsWindows, let chrome = stage.visit.shown?.chrome else {
      return nil
    }
    return WindowCardPresenter.state(
      stage.visit.named,
      chrome: chrome,
      look: preferences.windowCard.look,
      zooms: preferences.windowCard.zooms
    )
  }

  // When the keys row shows, as the person chose, but always while they talk to type, whose words and ends it holds,
  // while a tip says why they can't, while the card of the Mac's windows is open on it, and in full screen.
  private func rowKeys(fullScreen: Bool) -> ShowKeys {
    fullScreen || stage.talk.isOn || stage.tellsOfTalk || showsWindows ? .always : preferences.showKeys
  }

  // Whether the keys row would show now, were `keys` the person's choice, with its input held by the command palette
  // or not.
  private func shown(_ keys: ShowKeys, covered: Bool, held: Bool = false) -> KeyRowShown {
    let input = stage.pane.input
    return KeyRowShown.of(
      SettledChrome.room(stage.visit.shown?.chrome, settled: input.settled),
      covered: covered,
      keys: keys,
      helps: helps,
      sending: input.controlling || held,
      deck: input.roomIsTrackpad
    )
  }
}
