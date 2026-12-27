import SwiftUI

/// A code's parts in the colour they are given, on no ground, laid out on the whole tile: Echo's own two shapes, a dot
/// for each dark module and a ring round a disc for each corner mark, with Echo's mark in a clear circle in the middle.
/// Drawn from the modules, never from a scaled picture.
struct QRCodeParts: View {
  let modules: QRModules
  /// Whether Echo's mark is in the circle, which is clear without it.
  var hasMark = true

  var body: some View {
    let figure = QRCodeFigure(modules)
    Canvas { context, _ in
      context.fill(figure.dots, with: .foreground)
      context.fill(figure.rings, with: .foreground, style: FillStyle(eoFill: true))
      context.fill(figure.discs, with: .foreground)
    }
    .frame(width: PairCodeLayout.tile, height: PairCodeLayout.tile)
    .overlay {
      if hasMark {
        EchoMark(active: false)
          .frame(width: figure.mark.width, height: figure.mark.height)
          .position(x: figure.mark.midX, y: figure.mark.midY)
      }
    }
  }
}

#if DEBUG
  #Preview("In the text's colour, light and dark") {
    LightAndDark {
      if let modules = PreviewStates.pairCodeModules {
        QRCodeParts(modules: modules)
          .background(PreviewStates.windowGround)
      }
    }
  }
#endif
