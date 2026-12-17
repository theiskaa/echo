import EchoLink
import EchoUI
import EchoWire

/// What the stage tells whoever runs its visits: the viewport to ask the picture at, the scale a pinch asks for, the
/// control shortcut, a click while only watching, a press while something covers the picture, typing that would have
/// cut the person off, whether the Mac's focus is wanted, a picture that never drew, files another app drags over
/// the picture and lets go there, and the palette's key while controlling.
struct StageEvents {
  /// The picture's viewport, whenever the stage's size for it changes.
  var resized: (Viewport) -> Void
  /// Fit or 100%, as a pinch asks.
  var scale: (ViewerScale) -> Void
  /// Takes control or gives it back, as the control shortcut does.
  var toggle: () -> Void
  /// A click on the picture while only watching, so Control bounces.
  var watchingInput: () -> Void
  /// ⌘V while only watching, which pastes nothing there: the note says so, and Control bounces.
  var watchingPaste: () -> Void = {}
  /// A press on the picture while something covers it, so the list of Macs over it can go.
  var uncover: () -> Void
  /// A character typed that wasn't sent, as with the modifiers down it would lock the Mac or log out of it.
  var cutOff: (CutOff, Modifiers) -> Void
  /// Whether the Mac's focus is wanted, as the stage starts or stops wanting it.
  var focusWanted: (Bool) -> Void = { _ in }
  /// No picture drew though the Mac was asked for it again, a few times, so the visit says it can't show it.
  var noPicture: () -> Void = {}
  /// Files another app drags are over the picture, or no longer: whether they would go there if let go now.
  var dragging: (Bool) -> Bool = { _ in false }
  /// Items another app let go on the picture, at a place across and down the Mac's display.
  var dropped: (_ x: UInt16, _ y: UInt16, _ items: [HandedItem]) -> Void = { _, _, _ in }
  /// The palette's key went down while controlling: the command palette opens.
  var palette: () -> Void = {}

  /// Nothing to tell, before a visit's runner is attached.
  static let none = StageEvents(
    resized: { _ in },
    scale: { _ in },
    toggle: {},
    watchingInput: {},
    uncover: {},
    cutOff: { _, _ in }
  )
}
