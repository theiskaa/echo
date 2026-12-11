import SwiftUI

/// A QR code on its white tile, black on white in light and in dark, as a scanner needs: each module a whole number
/// of points with the quiet zone around them, drawn from the modules, never from a scaled picture.
struct QRCodeView: View {
  let modules: QRModules
  /// What VoiceOver calls it, never its contents.
  let label: String

  var body: some View {
    Canvas { context, _ in
      context.fill(marks, with: .color(Palette.codeDark))
    }
    .frame(width: tile, height: tile)
    .background(Palette.codeLight, in: RoundedRectangle(cornerRadius: PairCodeLayout.tileRadius))
    .accessibilityElement()
    .accessibilityLabel(label)
    .accessibilityAddTraits(.isImage)
  }

  private var tile: CGFloat {
    PairCodeLayout.tile(of: modules.side)
  }

  // Every dark module as one square, inside the quiet zone.
  private var marks: Path {
    let module = PairCodeLayout.module(of: modules.side)
    let margin = module * CGFloat(PairCodeLayout.quietZone)
    return Path { path in
      for (index, isDark) in modules.dark.enumerated() where isDark {
        let column = CGFloat(index % modules.side)
        let row = CGFloat(index / modules.side)
        path.addRect(CGRect(x: margin + column * module, y: margin + row * module, width: module, height: module))
      }
    }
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
