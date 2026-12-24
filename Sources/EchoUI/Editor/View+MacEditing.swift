import SwiftUI

extension View {
  /// Gives the row Rename and Edit Name and Icon… in its menu, between any items of its own, and the editor beside it
  /// while its Mac's name and icon are changed there (``MacEditing``).
  ///
  /// - Parameters:
  ///   - editor: The editor, if a Mac is being changed.
  ///   - target: The Mac the row stands for.
  ///   - rename: "Rename".
  ///   - editLook: "Edit Name and Icon…".
  ///   - send: Receives what the person does.
  ///   - first: The row's own items in its menu, over the two.
  ///   - items: The row's own items in its menu, under the two.
  /// - Returns: The row, with its menu and its editor.
  func macEditing(
    _ editor: MacEditorState?,
    for target: EditTarget,
    rename: String,
    editLook: String,
    send: @escaping (MainEvent) -> Void,
    @ViewBuilder first: @escaping () -> some View = { EmptyView() },
    @ViewBuilder items: @escaping () -> some View = { EmptyView() }
  ) -> some View {
    modifier(
      MacEditing(
        editor: editor,
        target: target,
        rename: rename,
        editLook: editLook,
        send: send,
        first: first,
        items: items
      )
    )
  }
}
