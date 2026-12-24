import SwiftUI

extension View {
  /// Presents the editor of a Mac's name and icon from this view while it is being changed here
  /// (``MacEditorPresenting``). A click or a swipe away keeps what it shows; after Save or Cancel its own closing keeps
  /// nothing more, as editing has ended.
  ///
  /// - Parameters:
  ///   - editor: The editor, if a Mac is being changed.
  ///   - target: The Mac this view stands for.
  ///   - place: Where this view is.
  ///   - arrowEdge: The side its arrow is on, as the system has it: on the Mac the side of this view the popover opens
  ///     from, on iOS the popover's own, which is across from it.
  ///   - oneColumn: Whether the window is one column wide, which a popover has no room in.
  ///   - send: Receives what the person does in it.
  /// - Returns: The view, presenting the editor while it is changed here.
  func macEditor(
    _ editor: MacEditorState?,
    for target: EditTarget,
    at place: EditPlace,
    arrowEdge: Edge,
    oneColumn: Bool = false,
    send: @escaping (MacEditorEvent) -> Void
  ) -> some View {
    modifier(
      MacEditorPresenting(
        editor: editor?.shows(target, at: place) == true ? editor : nil,
        arrowEdge: arrowEdge,
        oneColumn: oneColumn,
        send: send
      )
    )
  }
}
