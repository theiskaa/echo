import SwiftUI

/// A symbol on a soft square or circle, before a row's name; or on an icon's square, which stands off its row as an
/// app's icon does: its colour lighter at its top, a light rim round it, a glow of its colour under it, and its symbol
/// filled, the symbol's lesser parts softer.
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
      .symbolVariant(.fill)
      .symbolRenderingMode(.palette)
      .font(.system(size: iconSize, weight: .semibold))
      .foregroundStyle(foreground, foreground.opacity(MobileLayout.iconSymbolSoft))
      .shadow(
        color: Palette.shadow.opacity(MobileLayout.iconSymbolShadow),
        radius: ControlLayout.hairline,
        y: ControlLayout.hairline
      )
      .frame(width: side, height: side)
      .background {
        iconOutline
          .fill(Palette.iconGround(background))
          .shadow(
            color: background.opacity(MobileLayout.iconGlow),
            radius: MobileLayout.iconGlowRadius,
            y: MobileLayout.iconGlowDrop
          )
      }
      .overlay {
        iconOutline
          .strokeBorder(Palette.iconRim, lineWidth: MobileLayout.iconRim)
      }
      .accessibilityHidden(true)
  }

  private var iconOutline: RoundedRectangle {
    RoundedRectangle(cornerRadius: side * AppIconLayout.cornerShare, style: .continuous)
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
              symbol: section.symbol,
              side: MobileLayout.icon,
              iconSize: MobileLayout.iconSymbol,
              shape: .icon,
              background: section.tile,
              foreground: Palette.onAccent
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
