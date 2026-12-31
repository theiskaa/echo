/// Every message the input lane carries.
public enum InputMessage: Sendable, Equatable {
  /// The viewer received a frame.
  case frameAck(FrameAck)
  /// A key went down or up.
  case key(Key)
  /// The pointer moved.
  case pointer(Pointer)
  /// A pointer button went down or up.
  case click(Click)
  /// A scroll.
  case scroll(Scroll)
  /// Everything held goes up.
  case letGo(LetGo)
  /// The pointer left the picture with the primary button held.
  case draggedOut(DraggedOut)
  /// Text copied on the viewer, for the shared Mac's clipboard, pasted with no key of its own.
  case clipboard(ClipboardText)
  /// Text copied on the viewer and the ⌘V that pastes it, posted as one.
  case paste(PastedText)
  /// Text typed as text, not as keys.
  case text(TypedText)
  /// A system action for the shared Mac to carry out its own way.
  case systemAction(SystemActionRequest)
  /// The password for the shared Mac's own lock screen, typed there with Return only while it stands.
  case unlock(UnlockText)
  /// A window, an app or a menu command there to open, by what the shared Mac named it.
  case open(OpenThing)
}
