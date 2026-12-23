import EchoModel
import SwiftUI

extension DynamicViewContent {
  /// Lets the keys of one of Customize Keys' places be lifted, and make room for one dragged over them, inside
  /// ``KeyReorder``. Before iOS 27 it changes nothing.
  ///
  /// - Parameters:
  ///   - shelf: The place's name to the reordering.
  ///   - isOn: Whether they do.
  /// - Returns: The keys.
  @ViewBuilder func movable(on shelf: KeyRowEditorState.Shelf, isOn: Bool) -> some View {
    if #available(iOS 27.0, macOS 27.0, *) {
      Group {
        if isOn {
          reorderable(collectionID: shelf)
        } else {
          self
        }
      }
      .offset(y: KeyRowLayout.editorNudge)
    } else {
      self
    }
  }
}
