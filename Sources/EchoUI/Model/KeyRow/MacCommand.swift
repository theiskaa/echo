/// One of the Mac's commands the panel over the pad offers while ⌘ is held, each one ⌘ key away on a Mac's keyboard.
public enum MacCommand: String, CaseIterable, Hashable, Sendable {
  /// ⌘Z.
  case undo
  /// ⇧⌘Z.
  case redo
  /// ⌘X.
  case cut
  /// ⌘C.
  case copy
  /// ⌘V, which pastes what was copied here, as the row's Paste does.
  case paste
  /// ⌘A.
  case selectAll
  /// ⌘F.
  case find
  /// ⌘S.
  case save
  /// ⌘T.
  case newTab
  /// ⌘W.
  case closeWindow
  /// ⌘Q.
  case quitApp
  /// ⌘Tab, once: back to the app used before.
  case switchApp
  /// ⇧⌘4: a picture of a part of the Mac's screen, dragged out on the picture.
  case screenshot
}
