import EchoUI

/// The command palette as the window keeps it: whether it is open, what is typed in it, the row selected with the
/// arrows, whether its field has the keys, and the row run while it leaves, which runs once it is gone, once however
/// often it was pressed. Pure.
nonisolated struct PaletteSession: Equatable {
  /// Whether it is open.
  private(set) var isOpen = false
  /// What is typed in it.
  private(set) var query = ""
  /// The row selected with the arrows; nil for the first that runs.
  var chosen: PaletteAction?
  /// Whether its field has the keys.
  private(set) var typing = false
  /// How many copies and offers the visit had heard as it opened, so Bring What … Copied tells what came since.
  private(set) var heardAtOpen = 0
  // The row run, waiting for the palette to finish leaving.
  private var pending: PaletteAction?

  /// Opens it afresh, or closes it if it is open, as ⌘K does both.
  ///
  /// - Parameters:
  ///   - typing: Whether its field takes the keys at once, as when the keyboard opened it.
  ///   - heard: How many copies and offers the visit has heard.
  mutating func toggle(typing: Bool, heard: Int) {
    guard !isOpen else {
      close()
      return
    }
    self = PaletteSession(isOpen: true, typing: typing, heardAtOpen: heard)
  }

  /// What was typed changed: the selection goes back to the first row that runs.
  mutating func type(_ query: String) {
    self.query = query
    chosen = nil
  }

  /// Its field took the keys, or gave them up.
  mutating func focus(_ typing: Bool) {
    self.typing = typing
  }

  /// Esc: what was typed goes first, then the palette closes.
  mutating func escape() {
    if query.isEmpty {
      close()
    } else {
      type("")
    }
  }

  /// Closes it, with nothing to run.
  mutating func close() {
    isOpen = false
  }

  /// A row was run: the palette closes, and the row waits to run until it is gone. Only the first press of an open
  /// palette counts, so a double tap or a repeating Return runs it once.
  ///
  /// - Parameter action: The row's action, if it runs now.
  mutating func run(_ action: PaletteAction?) {
    guard isOpen, let action else {
      return
    }
    pending = action
    close()
  }

  /// The palette finished leaving: the row run, if any, runs now, once.
  ///
  /// - Returns: The row to run.
  mutating func dismissed() -> PaletteAction? {
    guard !isOpen else {
      return nil
    }
    defer { pending = nil }
    return pending
  }

  private init(isOpen: Bool, typing: Bool, heardAtOpen: Int) {
    self.isOpen = isOpen
    self.typing = typing
    self.heardAtOpen = heardAtOpen
  }

  /// A palette that is closed.
  init() {}
}
