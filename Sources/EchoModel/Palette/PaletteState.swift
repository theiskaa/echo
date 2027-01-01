/// The command palette: a search field over Echo's own actions in sections, the actions run lately first, then the
/// windows and apps of a Mac that names them, the chosen one lit for Return, each row greyed under its reason while it
/// can't run, and, for a keyboard, how it is driven. One state for every width.
public struct PaletteState: Equatable, Sendable {
  /// "Actions": what VoiceOver calls it.
  public var title: String
  /// "Search Actions", or "Search Actions and Studio" where the Mac also says what it can open.
  public var prompt: String
  /// "Search Actions" either way, where the longer words have no room.
  public var shortPrompt: String
  /// "Close", the round button beside the field where it is touched.
  public var close: String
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
  /// How a hardware keyboard drives it, as keys at its foot; none without one.
  public var hints: [PaletteHint]
  /// Whether the search field has the keys: as it opens, however it was opened, and until the person moves to the list.
  public var typing: Bool
  /// Whether the on-screen keyboard comes up as its field takes the keys, as no hardware keyboard is attached: the
  /// panel then comes as the keyboard does, on its curve.
  public var softKeyboard: Bool
  /// The first row's thing whose icon is still to come from the Mac; nil once every row has its own.
  public var awaitsIcon: MacThing?

  /// Creates the state.
  public init(
    title: String,
    prompt: String,
    shortPrompt: String? = nil,
    close: String,
    clear: String,
    query: String = "",
    sections: [PaletteSection],
    chosen: PaletteAction? = nil,
    empty: String? = nil,
    hints: [PaletteHint] = [],
    typing: Bool = false,
    softKeyboard: Bool = false,
    awaitsIcon: MacThing? = nil
  ) {
    self.title = title
    self.prompt = prompt
    self.shortPrompt = shortPrompt ?? prompt
    self.close = close
    self.clear = clear
    self.query = query
    self.sections = sections
    self.chosen = chosen
    self.empty = empty
    self.hints = hints
    self.typing = typing
    self.softKeyboard = softKeyboard
    self.awaitsIcon = awaitsIcon
  }

  /// The row lit for Return: the chosen one while the field has the keys or something is typed; nil while the list
  /// has them with nothing typed.
  public var lit: PaletteAction? {
    typing || !query.isEmpty ? chosen : nil
  }

  /// The row the list keeps in sight: the lit one, as it opens, as the arrows move it past the list's edge and as a
  /// keyboard coming up shortens the list; nil, the list's top, while none is lit.
  public var scrollTarget: PaletteAction? {
    lit
  }

  /// Every row shown, in order.
  public var rows: [PaletteRow] {
    sections.flatMap(\.rows)
  }
}
