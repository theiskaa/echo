import SwiftUI

/// Presents the editor of a Mac's name and icon from the view it stands on: in a popover beside it, or as a page of a
/// sheet (``MacEditorPage``) where a popover has no room, in a window one column wide or as low as a phone held
/// sideways.
struct MacEditorPresenting: ViewModifier {
  /// The editor while the Mac is being changed here; nil otherwise.
  let editor: MacEditorState?
  let arrowEdge: Edge
  let oneColumn: Bool
  let send: (MacEditorEvent) -> Void
  @Environment(\.verticalSizeClass) private var heightClass

  func body(content: Content) -> some View {
    content
      .popover(
        isPresented: Binding(get: { editor != nil }, set: { if !$0 { send(.save) } }),
        arrowEdge: arrowEdge
      ) {
        if let editor {
          if oneColumn || heightClass == .compact {
            MacEditorPage(editor: editor, send: send)
              .presentationSizing(.form)
              .presentationCompactAdaptation(.sheet)
          } else {
            MacEditor(editor: editor, send: send)
              // Solid, as the list behind showed through the letters.
              #if os(iOS)
                .presentationBackground(Colors.page)
              #endif
          }
        }
      }
  }
}
