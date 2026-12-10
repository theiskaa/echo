import EchoUI
import EchoWire

/// What the stage tells whoever runs its visits: the viewport to ask the picture at, the scale a pinch asks for, the
/// control shortcut, and a click while only watching.
struct StageEvents {
  /// The picture's viewport, whenever the stage's size for it changes.
  var resized: (Viewport) -> Void
  /// Fit or 100%, as a pinch asks.
  var scale: (ViewerScale) -> Void
  /// Takes control or gives it back, as the control shortcut does.
  var toggle: () -> Void
  /// A click on the picture while only watching, so Control bounces.
  var watchingInput: () -> Void

  /// Nothing to tell, before a visit's runner is attached.
  static let none = StageEvents(resized: { _ in }, scale: { _ in }, toggle: {}, watchingInput: {})
}
