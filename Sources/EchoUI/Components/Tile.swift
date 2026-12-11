import SwiftUI

/// A symbol on a soft square or circle, before a row's name; or on an icon's square in its colour, lit from above as
/// an app's icon is, the symbol filled in white at a share of the square's side.
struct Tile: View {
  enum Shape {
    case square
    case circle
    /// A square with an app icon's corners, lit from above.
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
      icon
    }
  }

  private var icon: some View {
    Image(systemName: symbol)
      .iconSymbol(size: side * IconLayout.iconSymbolShare)
      .frame(width: side, height: side)
      .background(
        Palette.iconGround(background),
        in: RoundedRectangle(cornerRadius: side * AppIconLayout.cornerShare, style: .continuous)
      )
      .accessibilityHidden(true)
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

  #Preview("Every section's icon, light and dark") {
    let sections: [SettingsSection] = [.general, .sharing, .macs, .picture, .keyboard, .touch, .about]
    VStack(spacing: 0) {
      ForEach([ColorScheme.light, .dark], id: \.self) { scheme in
        HStack(spacing: Spacing.m) {
          ForEach(sections) { section in
            Tile(
              symbol: section.tileSymbol,
              side: IconLayout.icon,
              shape: .icon,
              background: section.tile
            )
          }
        }
        .padding(Spacing.l)
        .background(Palette.card)
        .environment(\.colorScheme, scheme)
      }
    }
  }
#endif
