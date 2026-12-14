/// One of the Mac's commands the panel over the pad offers while ⌘ is held, and the menu named for the Mac, each one
/// ⌘ key away on a Mac's keyboard.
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
  /// ⌘W, which closes a tab where the app has tabs.
  case closeWindow
  /// ⌘M.
  case minimize
  /// ⌘H.
  case hideApp
  /// ⌘B, named by its keys, as apps give it different meanings: Bold in one, Build in another.
  case commandB
  /// ⌘Q.
  case quitApp
  /// ⌘Tab, once: back to the app used before.
  case switchApp
  /// ⇧⌘4: a picture of a part of the Mac's screen, dragged out on the picture.
  case screenshot
  /// ⇧⌘5: the Mac's screenshot and screen recording toolbar.
  case screenshotToolbar
}
