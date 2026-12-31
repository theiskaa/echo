/// What the person does in the command palette.
public enum PaletteEvent: Equatable, Sendable {
  /// Typed in its search field: the field's text now.
  case query(String)
  /// The search field took the keys, by a tap in it or a letter typed on a keyboard (true), or gave them up.
  case typing(Bool)
  /// Ran a row, by a tap.
  case run(PaletteAction)
  /// Pressed Return: the selected row runs.
  case runChosen
  /// Moved the selection with the keyboard's arrows: a row down, or up for a negative step.
  case step(Int)
  /// Pressed Esc: what was typed goes first, then the palette closes.
  case escape
  /// Closed it, with Done, a tap outside, a pull down, ⌘K or VoiceOver's escape.
  case close
  /// Shows a row whose icon is still to come from the Mac.
  case wantsIcon(MacThing)
  /// A card or a sheet of it came on screen.
  case appeared
  /// A card or a sheet of it finished leaving the screen, so once none is left, what was run may show what it brings,
  /// as a picker.
  case dismissed
}
