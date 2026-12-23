import EchoModel
import SwiftUI

extension View {
  /// Lets a finger lift a key's tile, and that alone, to drag it or into its menu.
  ///
  /// - Parameter row: The key.
  /// - Returns: The view, its tile lifting.
  @ViewBuilder func keyLift(_ row: KeyRowEditorState.Row) -> some View {
    let lifting = contentShape(.dragPreview, KeyTileShape())
      .menuLift(KeyTileShape())
    if #available(iOS 27.0, macOS 27.0, *) {
      lifting
    } else {
      lifting
        .onDrag {
          let text = NSItemProvider(object: row.dragged as NSString)
          // Read at once where the key is, while the text itself comes only later.
          text.suggestedName = row.dragged
          return text
        }
    }
  }
}
