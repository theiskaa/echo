import SwiftUI

/// What a row that stands for a Mac carries for changing it: Rename and Edit Name and Icon… in its menu, over any
/// items of the row's own, and the editor beside it while its Mac's name and icon are changed there.
struct MacEditing<Items: View>: ViewModifier {
  let editor: MacEditorState?
  let target: EditTarget
  /// "Rename" and "Edit Name and Icon…".
  let rename: String
  let editLook: String
  let send: (MainEvent) -> Void
  /// The row's own items, under the two.
  @ViewBuilder let items: () -> Items

  func body(content: Content) -> some View {
    content
      .contextMenu {
        Button(rename) { send(.edit(target, .inPlace)) }
        Button(editLook) { send(.edit(target, .onRow)) }
        items()
      }
      .macEditor(editor, for: target, at: .onRow, arrowEdge: .trailing) { send(.editor($0)) }
  }
}
