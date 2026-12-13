import SwiftUI

/// A QR code on its white tile, dark on white in light and in dark, as a scanner needs: Echo's own two shapes, a dot
/// for each dark module and a ring round a disc for each corner mark, with Echo's mark in a clear circle in the
/// middle and the quiet zone around them. Drawn from the modules, never from a scaled picture.
struct QRCodeView: View {
  let modules: QRModules
  /// What VoiceOver calls it, never its contents.
  let label: String

  var body: some View {
    let figure = QRCodeFigure(modules)
    Canvas { context, _ in
      context.fill(figure.dots, with: .color(Palette.codeDark))
      context.fill(figure.rings, with: .color(Palette.codeDark), style: FillStyle(eoFill: true))
      context.fill(figure.discs, with: .color(Palette.codeDark))
    }
    .frame(width: PairCodeLayout.tile, height: PairCodeLayout.tile)
    .overlay {
      EchoMark(active: false)
        .foregroundStyle(Palette.codeDark)
        .frame(width: figure.mark.width, height: figure.mark.height)
        .position(x: figure.mark.midX, y: figure.mark.midY)
    }
    .background(Palette.codeLight, in: RoundedRectangle(cornerRadius: PairCodeLayout.tileRadius))
    .accessibilityElement()
    .accessibilityLabel(label)
    .accessibilityAddTraits(.isImage)
  }
}

#if DEBUG
  #Preview("A code, the same in light and dark") {
    LightAndDark {
      if let modules = PreviewStates.pairCodeModules {
        QRCodeView(modules: modules, label: "Code to scan with Echo on your iPhone or iPad")
          .padding(Spacing.xl)
          .background(Palette.window)
      }
    }
  }
#endif
