import SwiftUI

/// What a row that stands for a Mac carries for changing it: Rename and Edit Name and Icon… in its menu, between any
/// items of the row's own, and the editor beside it while its Mac's name and icon are changed there.
struct MacEditing<First: View, Items: View>: ViewModifier {
  let editor: MacEditorState?
  let target: EditTarget
  /// "Rename" and "Edit Name and Icon…".
  let rename: String
  let editLook: String
  let send: (MainEvent) -> Void
  /// The row's own items, over the two.
  @ViewBuilder let first: () -> First
  /// The row's own items, under the two.
  @ViewBuilder let items: () -> Items

  func body(content: Content) -> some View {
    content
      .contextMenu {
        first()
        Button(rename) { send(.edit(target, .inPlace)) }
        Button(editLook) { send(.edit(target, .onRow)) }
        items()
      }
      .macEditor(editor, for: target, at: .onRow, arrowEdge: .trailing) { send(.editor($0)) }
  }
}

#if DEBUG
  #Preview("A row with an item of its own over and under the two in its menu") {
    let sidebar = PreviewStates.sidebarHome
    let mac = sidebar.macs[0]
    MacRowLabel(symbol: mac.symbol, name: mac.name, detail: mac.detail, dot: mac.dot?.color, isDimmed: mac.isDimmed)
      .macEditing(
        sidebar.editor,
        for: .mac(mac.id),
        rename: sidebar.rename,
        editLook: sidebar.editLook,
        send: { _ in },
        first: { Text(mac.open) },
        items: { Text(PreviewStates.macForget.title) }
      )
      .sampleSidebar()
  }
#endif
