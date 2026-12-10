import SwiftUI

/// A symbol on a soft square or circle, before a row's name; or on an icon's square in its colour, which stands off
/// its row as an app's icon does, the symbol filled in white.
struct Tile: View {
  enum Shape {
    case square
    case circle
    /// A square with an app icon's corners, standing off its ground.
    case icon
  }

  let symbol: String
  var side = ControlLayout.tile
  var iconSize = ControlLayout.tileIcon
  var shape = Shape.circle
  var background = Palette.fill
  var foreground = Palette.label

  var body: some View {
    switch shape {
    case .square, .circle:
      Image(systemName: symbol)
        .font(.system(size: iconSize))
        .foregroundStyle(foreground)
        .frame(width: side, height: side)
        .background(background, in: RoundedRectangle(cornerRadius: shape == .circle ? side / 2 : Radius.tile))
        .accessibilityHidden(true)
    case .icon:
      icon
    }
  }

  private var icon: some View {
    Image(systemName: symbol)
      .iconSymbol(size: iconSize)
      .frame(width: side, height: side)
      .background {
        RoundedRectangle(cornerRadius: side * AppIconLayout.cornerShare, style: .continuous)
          .iconFace(background)
      }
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
    let sections: [SettingsSection] = [.general, .macs, .keyboard, .touch, .picture, .about]
    VStack(spacing: 0) {
      ForEach([ColorScheme.light, .dark], id: \.self) { scheme in
        HStack(spacing: Spacing.m) {
          ForEach(sections) { section in
            Tile(
              symbol: section.tileSymbol,
              side: MobileLayout.icon,
              iconSize: MobileLayout.iconSymbol,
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
