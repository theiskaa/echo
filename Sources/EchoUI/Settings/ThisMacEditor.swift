import SwiftUI

/// The editor of this Mac's name and icon, hanging from Edit… on this Mac's page.
struct ThisMacEditor: ViewModifier {
  let editor: MacEditorState?
  let send: (SettingsEvent) -> Void

  func body(content: Content) -> some View {
    content
      .macEditor(editor, for: .thisMac, at: .onRow, arrowEdge: .bottom) { send(.editor($0)) }
  }
}
