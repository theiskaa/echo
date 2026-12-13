import SwiftUI

/// A symbol on a soft square or circle, before a row's name; or a setting's row icon, the quiet grey one
/// (``IconTile``, ``TileLook/row``).
struct Tile: View {
  enum Shape {
    case square
    case circle
    /// A setting's icon, in a row's quiet grey.
    case icon
  }

  let symbol: String
  var side = ControlLayout.tile
  var iconSize = ControlLayout.tileIcon
  var shape = Shape.circle
  /// A square's corner.
  var corner = Radius.tile
  var background = Palette.fill
  var foreground = Palette.label

  var body: some View {
    switch shape {
    case .square, .circle:
      Image(systemName: symbol)
        .font(.system(size: iconSize))
        .foregroundStyle(foreground)
        .frame(width: side, height: side)
        .background(background, in: RoundedRectangle(cornerRadius: shape == .circle ? side / 2 : corner))
        .accessibilityHidden(true)
    case .icon:
      IconTile(symbol: symbol, look: .row, side: side)
    }
  }
}

#if DEBUG
  #Preview("Circle and square") {
    HStack {
      Tile(symbol: "display")
      Tile(symbol: "laptopcomputer", shape: .square)
    }
    .padding()
  }
#endif
