import SwiftUI

/// A settings icon, the one place one is drawn, at any side: on the Mac's sidebar and in its rows, on iOS's first page
/// and in its rows. As glass: a square with an app icon's corners in its colour, lit from the top, a rim brighter along
/// its top inside its edge, and the symbol filled in white, fitted to a box so wide symbols and round ones look one
/// size, with a faint shadow under it. As the app icon: Echo's own, in miniature. Either stands on a faint shadow.
struct IconTile: View {
  let symbol: String
  let look: TileLook
  let side: CGFloat

  var body: some View {
    tile
      .frame(width: side, height: side)
      .compositingGroup()
      .shadow(color: Palette.tileShadow, radius: side * TileLayout.shadowBlur, y: side * TileLayout.shadowDrop)
      .accessibilityHidden(true)
  }

  @ViewBuilder private var tile: some View {
    switch look {
    case .glass(let top, let foot):
      glass(top: top, foot: foot)
    case .appIcon:
      AppIconArt(side: side)
    }
  }

  private func glass(top: Color, foot: Color) -> some View {
    glyph
      .frame(width: side, height: side)
      .background {
        shape
          .fill(LinearGradient(colors: [top, foot], startPoint: .top, endPoint: .bottom))
          .overlay {
            shape
              .fill(sheen)
          }
      }
      .overlay {
        shape
          .strokeBorder(rim, lineWidth: max(side * TileLayout.rimShare, TileLayout.thinnestRim))
      }
  }

  private var glyph: some View {
    Image(systemName: symbol)
      .resizable()
      .scaledToFit()
      .symbolVariant(.fill)
      .fontWeight(TileLayout.glyphWeight)
      .foregroundStyle(Palette.onAccent)
      .frame(width: side * TileLayout.glyphBox.width, height: side * TileLayout.glyphBox.height)
      .shadow(
        color: Palette.tileGlyphShadow,
        radius: side * TileLayout.glyphShadowBlur,
        y: side * TileLayout.glyphShadowDrop
      )
  }

  private var shape: RoundedRectangle {
    RoundedRectangle(cornerRadius: side * AppIconLayout.cornerShare, style: .continuous)
  }

  private var sheen: LinearGradient {
    LinearGradient(
      stops: [
        .init(color: Palette.tileSheen, location: 0),
        .init(color: .clear, location: TileLayout.sheenEnd),
      ],
      startPoint: .top,
      endPoint: .bottom
    )
  }

  private var rim: LinearGradient {
    LinearGradient(
      stops: [
        .init(color: Palette.tileRimLight, location: 0),
        .init(color: .clear, location: TileLayout.rimLightEnd),
        .init(color: .clear, location: TileLayout.rimShadeStart),
        .init(color: Palette.tileRimShade, location: 1),
      ],
      startPoint: .top,
      endPoint: .bottom
    )
  }
}

#if DEBUG
  #Preview("Every section's and a row's, at the Mac sidebar's, a Mac row's and iOS's sides, light and dark") {
    let sections: [SettingsSection] = [.sharing, .macs, .picture, .keyboard, .touch, .about]
    let sides = [SettingsLayout.sectionTile, FormLook.card.tile, IconLayout.icon]
    LightAndDark {
      VStack(alignment: .leading, spacing: Spacing.m) {
        ForEach(sides, id: \.self) { side in
          HStack(spacing: Spacing.m) {
            ForEach(sections) { section in
              IconTile(symbol: section.symbol, look: section.tile, side: side)
            }
            IconTile(symbol: "power", look: .row, side: side)
            IconTile(symbol: "iphone.radiowaves.left.and.right", look: .row, side: side)
          }
        }
      }
      .padding(Spacing.l)
      .background(Palette.groundRecessed)
    }
  }
#endif
