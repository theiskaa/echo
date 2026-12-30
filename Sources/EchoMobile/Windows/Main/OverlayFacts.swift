import EchoUI

/// What stands over the window and its picture, each already drawn by its own presenter: Settings and Help › Gestures
/// while open, whether the person opened the saving mark's card, the keys row and the strip of typed text while they
/// show, what the bar's View menu holds after the controls, and the command palette while open.
nonisolated struct OverlayFacts {
  /// Settings, while open.
  var settings: MobileSettingsState?
  /// Help › Gestures, while open.
  var gestures: GestureListState?
  /// Whether the person opened the card of the bar's saving mark; it shows while the bar has the mark.
  var savingOpen = false
  /// The keys row, while it shows.
  var keys: KeyRowState?
  /// The strip of typed text over the row, while this device holds text.
  var strip: TypingStripState?
  /// What the bar's View menu holds after the controls, while there is a visit.
  var windowItems: WindowItemsState
  /// The command palette, while open.
  var palette: PaletteState?
  /// Full screen as it stands.
  var fullScreen: FullScreenFacts?
}
