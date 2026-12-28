import SwiftUI

/// A QR code on its white tile, dark on white in light and in dark, as a scanner needs, with the quiet zone around it.
struct QRCodeView: View {
  let modules: QRModules
  /// What VoiceOver calls it, never its contents.
  let label: String
  /// How wide it draws: the laid-out tile scaled down whole, so its modules keep their quiet zone.
  var side: CGFloat = PairCodeLayout.tile

  var body: some View {
    QRCodeParts(modules: modules)
      .foregroundStyle(Colors.codeDark)
      .background(Colors.codeLight, in: RoundedRectangle(cornerRadius: PairCodeLayout.tileRadius))
      .scaleEffect(side / PairCodeLayout.tile)
      .frame(width: side, height: side)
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
          .background(PreviewStates.windowGround)
      }
    }
  }
#endif
