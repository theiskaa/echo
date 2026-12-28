import EchoModel
import SwiftUI

/// The symbol of a device, by the name ``MacIcon/symbol`` gives it: the system's, or Omarchy's mark, which stands in a
/// symbol's room and so follows the font, the weight and the colour around it as a symbol does. Every device is drawn
/// through it, as the system draws nothing for a name that isn't its own.
struct DeviceSymbol: View {
  let name: String

  var body: some View {
    if name == MacIcon.omarchy.symbol {
      Image(systemName: OmarchyLayout.room)
        .hidden()
        .overlay {
          OmarchyMark()
        }
    } else {
      Image(systemName: name)
    }
  }

  /// The device drawn thin and as large as fits, as a page's or a message's figure.
  @ViewBuilder static func figure(_ name: String, fitting size: CGSize) -> some View {
    if name == MacIcon.omarchy.symbol {
      OmarchyMark(line: OmarchyLayout.thinLine)
        .frame(height: size.height * OmarchyLayout.figureShare)
        .frame(width: size.width, height: size.height)
    } else {
      Image(systemName: name)
        .resizable()
        .scaledToFit()
        .fontWeight(.thin)
        .frame(width: size.width, height: size.height)
    }
  }

  /// The device for a menu's item, in the menu's own colour. A menu shows only a picture already made: on iOS 26 it
  /// leaves out one drawn by a closure.
  static func menuImage(_ name: String) -> Image {
    guard name == MacIcon.omarchy.symbol else {
      return Image(systemName: name)
    }
    let renderer = ImageRenderer(
      content: OmarchyMark()
        .foregroundStyle(Colors.label)
        .frame(width: OmarchyLayout.menu, height: OmarchyLayout.menu)
    )
    renderer.scale = TileLayout.inkScale
    guard let mark = renderer.cgImage else {
      return Image(systemName: OmarchyLayout.room)
    }
    return Image(decorative: mark, scale: TileLayout.inkScale)
      .renderingMode(.template)
  }
}

#if DEBUG
  #Preview("Every computer to choose, in a row and as a figure, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        HStack(spacing: Spacing.m) {
          ForEach(MacIcon.macs, id: \.self) { icon in
            Tile(symbol: icon.symbol)
          }
        }
        HStack(spacing: Spacing.l) {
          ForEach([MacIcon.macStudio, .laptop, .omarchy], id: \.self) { icon in
            DeviceSymbol.figure(icon.symbol, fitting: MainLayout.pageDevice)
          }
        }
      }
      .padding(Spacing.l)
    }
  }
#endif
