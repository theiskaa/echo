/// The command palette: a search field over Echo's own actions in sections, the chosen one lit for Return, each row
/// greyed under its reason while it can't run, and, for a keyboard, how it is driven. One state for every width: a
/// narrow room stands it as a sheet, a wide one as a card in the middle.
public struct PaletteState: Equatable, Sendable {
  /// "Actions".
  public var title: String
  /// "Search actions".
  public var prompt: String
  /// "Done".
  public var done: String
  /// "Clear", the button that empties the search field.
  public var clear: String
  /// What the person typed.
  public var query: String
  /// The sections, with the rows that match what was typed, best first while searching.
  public var sections: [PaletteSection]
  /// The row Return runs, lit; nil while no row that matches can run.
  public var chosen: PaletteAction?
  /// What shows in the list's place when no row matches; nil while one does.
  public var empty: String?
  /// How the keyboard drives it: "Return runs it", "Esc closes", and how it opens while controlling a Mac; none
  /// without a hardware keyboard, whose keys they are.
  public var hints: [String]
  /// Whether the search field takes the keys as it opens, as when opened with the keyboard; by touch, the list shows
  /// whole without the on-screen keyboard over it.
  public var typing: Bool

  /// Creates the state.
  public init(
    title: String,
    prompt: String,
    done: String,
    clear: String,
    query: String = "",
    sections: [PaletteSection],
    chosen: PaletteAction? = nil,
    empty: String? = nil,
    hints: [String] = [],
    typing: Bool = false
  ) {
    self.title = title
    self.prompt = prompt
    self.done = done
    self.clear = clear
    self.query = query
    self.sections = sections
    self.chosen = chosen
    self.empty = empty
    self.hints = hints
    self.typing = typing
  }

  /// The row lit for Return: the chosen one while the keyboard drives the palette, as when it opened by the keyboard
  /// or something is typed; nil while it opened by touch with nothing typed.
  public var lit: PaletteAction? {
    typing || !query.isEmpty ? chosen : nil
  }

  /// Every row shown, in order.
  public var rows: [PaletteRow] {
    sections.flatMap(\.rows)
  }
}
