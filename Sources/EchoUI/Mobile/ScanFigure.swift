import SwiftUI

/// A drawing of what scanning is: a Mac whose screen shows Echo's code on a sheet, and a phone beside it with the code
/// in its viewfinder. Drawn from shapes in the palette's colours, so it follows light and dark, at the width it is
/// given. Hidden from VoiceOver: the sentences under it say it.
struct ScanFigure: View {
  var body: some View {
    Canvas { context, size in
      let width = size.width
      func shape(_ part: CGRect, corner: CGFloat) -> Path {
        let drawn = ScanLayout.drawn(part, in: width)
        let radius = corner * width / ScanLayout.figure.width
        return Path(roundedRect: drawn, cornerRadius: radius)
      }
      context.fill(shape(ScanLayout.mac, corner: ScanLayout.macCorner), with: .color(Palette.fill))
      context.fill(shape(ScanLayout.menuBar, corner: ScanLayout.macCorner), with: .color(Palette.fill))
      context.fill(shape(ScanLayout.sheet, corner: ScanLayout.sheetCorner), with: .color(Palette.listCard))
      context.fill(shape(ScanLayout.code, corner: ScanLayout.codeCorner), with: .color(Palette.onAccent))
      for module in ScanLayout.modules {
        context.fill(shape(module, corner: ScanLayout.moduleCorner), with: .color(Palette.shadow))
      }
      context.fill(shape(ScanLayout.phone, corner: ScanLayout.phoneCorner), with: .color(Palette.listCard))
      context.stroke(
        shape(ScanLayout.phone, corner: ScanLayout.phoneCorner),
        with: .color(Palette.device),
        lineWidth: ScanLayout.outline
      )
      context.fill(shape(ScanLayout.phoneScreen, corner: ScanLayout.phoneScreenCorner), with: .color(Palette.fill))
      context.fill(shape(ScanLayout.seen, corner: ScanLayout.seenCorner), with: .color(Palette.onAccent))
      var finder = context.resolve(Image(systemName: "viewfinder"))
      finder.shading = .color(.accentColor)
      context.draw(finder, in: ScanLayout.drawn(ScanLayout.finder, in: width))
    }
    .aspectRatio(ScanLayout.figure, contentMode: .fit)
    .background(Palette.fillSoft, in: RoundedRectangle(cornerRadius: ScanLayout.figureCorner))
    .accessibilityHidden(true)
  }
}

#if DEBUG
  #Preview("A Mac showing its code and a phone scanning it, light and dark") {
    LightAndDark {
      ScanFigure()
        .frame(width: ScanLayout.figure.width)
        .padding()
        .background(Palette.listCard)
    }
  }
#endif
