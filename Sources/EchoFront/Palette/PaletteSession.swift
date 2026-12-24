import EchoModel

/// The command palette as the window keeps it: open, leaving or gone; what is typed in it, the row selected with the
/// arrows, whether its field has the keys, and the row run while it leaves, which runs once it is gone, once however
/// often it was pressed. It is gone once every card or sheet of it that came on screen has left, or at once where none
/// came. From its open until it is gone it holds the picture's input, so nothing typed reaches the Mac while it comes
/// or goes. Pure.
package struct PaletteSession: Equatable {
  // Where the palette is: gone, open, or leaving with the row run, if any, waiting for it to be gone.
  private enum Phase: Equatable {
    case gone
    case open
    case leaving(PaletteRun?)
  }

  private var phase = Phase.gone
  // How many cards and sheets of it came on screen and have yet to finish leaving, as one becomes the other, or came
  // late, after it was gone.
  private var onScreen = 0
  /// What is typed in it.
  package private(set) var query = ""
  /// The row selected with the arrows, or lit as it last drew (``drew(lit:)``); nil for the first that runs.
  package var chosen: PaletteAction?
  /// Whether its field has the keys.
  package private(set) var typing = false
  /// How many copies and offers the visit had heard as it opened, so Bring What … Copied tells what came since.
  package private(set) var heardAtOpen = 0

  /// Whether it is open, and draws.
  package var isOpen: Bool {
    phase == .open
  }

  /// Whether it holds the picture's input: from its open until it is gone, leaving included.
  package var holds: Bool {
    phase != .gone
  }

  /// Opens it afresh, its field taking the keys however it was opened, so a keyboard comes up to search at once, or
  /// closes it if it is open, as ⌘K does both. While it leaves, nothing: it opens again only once it is gone, so the
  /// row run as it left still runs, and its leaving is never taken for a newer one's.
  ///
  /// - Parameter heard: How many copies and offers the visit has heard.
  package mutating func toggle(heard: Int) {
    switch phase {
    case .open:
      close()
    case .leaving:
      break
    case .gone:
      self = PaletteSession(phase: .open, onScreen: onScreen, typing: true, heardAtOpen: heard)
    }
  }

  /// What was typed changed: the selection goes back to the first row that runs.
  package mutating func type(_ query: String) {
    self.query = query
    chosen = nil
  }

  /// It drew with a row lit, which stays the one selected while it runs: a row before it that comes to run, as Look
  /// Again does once a look ends, never takes Return from it.
  ///
  /// - Parameter lit: The row lit; nil for none.
  package mutating func drew(lit: PaletteAction?) {
    chosen = lit
  }

  /// Its field took the keys, or gave them up.
  package mutating func focus(_ typing: Bool) {
    self.typing = typing
  }

  /// Esc: what was typed goes first, then the palette closes.
  package mutating func escape() {
    if query.isEmpty {
      close()
    } else {
      type("")
    }
  }

  /// Closes it, with nothing to run.
  package mutating func close() {
    if isOpen {
      phase = .leaving(nil)
    }
  }

  /// A row was run: the palette closes, and the row waits to run until it is gone. Only the first press of an open
  /// palette counts, so a double tap or a repeating Return runs it once.
  ///
  /// - Parameter run: The row's action and what it aims at, if it runs now.
  package mutating func run(_ run: PaletteRun?) {
    guard isOpen, let run else {
      return
    }
    phase = .leaving(run)
  }

  /// A card or a sheet of it came on screen: it is gone only once that one has left too.
  package mutating func appeared() {
    onScreen += 1
  }

  /// A card or a sheet of it finished leaving. Once it leaves with none left on screen, it is gone, and the row run, if
  /// any, runs now, once. Told while it is open, as when it moves from a card to a sheet, it stays open.
  ///
  /// - Returns: The row to run.
  package mutating func dismissed() -> PaletteRun? {
    onScreen = max(onScreen - 1, .zero)
    return settled()
  }

  /// It is gone at once if it leaves with nothing of it on screen, as when it closed before it ever came, since no
  /// leaving will be told then.
  ///
  /// - Returns: The row run, which runs now; nil for none, and while it waits for something of it to leave.
  package mutating func settled() -> PaletteRun? {
    guard case .leaving(let run) = phase, onScreen == .zero else {
      return nil
    }
    phase = .gone
    return run
  }

  private init(phase: Phase, onScreen: Int, typing: Bool, heardAtOpen: Int) {
    self.phase = phase
    self.onScreen = onScreen
    self.typing = typing
    self.heardAtOpen = heardAtOpen
  }

  /// A palette that is gone.
  package init() {}
}
