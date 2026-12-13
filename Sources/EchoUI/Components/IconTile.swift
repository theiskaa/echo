import SwiftUI

/// An icon in its colour, as Settings shows its sections on the Mac's sidebar and on iOS's first page: a square with
/// an app icon's corners, lit from above, the symbol filled in white at a share of its side. The one place an icon's
/// artwork is drawn; only its side differs where it stands.
struct IconTile: View {
  let symbol: String
  let tint: Color
  let side: CGFloat

  var body: some View {
    Image(systemName: symbol)
      .iconSymbol(size: side * IconLayout.iconSymbolShare)
      .frame(width: side, height: side)
      .background(
        Palette.iconGround(tint),
        in: RoundedRectangle(cornerRadius: side * AppIconLayout.cornerShare, style: .continuous)
      )
      .accessibilityHidden(true)
  }
}

#if DEBUG
  #Preview("Every section's, at the Mac sidebar's side and iOS's, light and dark") {
    let sections: [SettingsSection] = [.sharing, .macs, .picture, .keyboard, .touch, .about]
    LightAndDark {
      VStack(alignment: .leading, spacing: Spacing.m) {
        ForEach([SettingsLayout.sectionTile, IconLayout.icon], id: \.self) { side in
          HStack(spacing: Spacing.m) {
            ForEach(sections) { section in
              IconTile(symbol: section.symbol, tint: section.tint, side: side)
            }
          }
        }
      }
      .padding(Spacing.l)
      .background(Palette.card)
    }
  }
#endif
