import SwiftUI

/// A key's tile in Customize Keys, at the top of what holds it: what a finger lifts, to drag it or into its menu, so a
/// key to add lifts without the name under it.
struct KeyTileShape: Shape {
  func path(in rect: CGRect) -> Path {
    let side = KeyRowLayout.editorTile
    return RoundedRectangle(cornerRadius: KeyRowLayout.tileCorner, style: .continuous)
      .path(in: CGRect(x: rect.midX - side / 2, y: rect.minY, width: side, height: side))
  }
}
