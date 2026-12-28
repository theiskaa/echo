import SwiftUI

/// The look of a code where none shows, in the text's colour, faint and out of focus. Never the code that was there,
/// which stays good for half a minute after it goes.
struct QRCodeGhost: View {
  /// Whether a code is on its way: a spinner turns where Echo's mark goes.
  var isComing = false
  // Dark or light by the last bit of each place's square root: as good as random, the same every time, and nothing a
  // scanner can read.
  private static let modules: QRModules? = {
    let places = 0..<QRCodeLook.ghostSide * QRCodeLook.ghostSide
    let dark = places.map { index in
      let place = Double(index)
      return place.squareRoot().significandBitPattern & 1 == 1
    }
    return QRModules(side: QRCodeLook.ghostSide, dark: dark)
  }()

  var body: some View {
    if let modules = Self.modules {
      QRCodeParts(modules: modules, hasMark: !isComing)
        .scaleEffect(PairCodeLayout.shownScale)
        .frame(width: PairCodeLayout.shown, height: PairCodeLayout.shown)
        .blur(radius: QRCodeLook.ghostBlur)
        .opacity(QRCodeLook.ghostOpacity)
        .accessibilityHidden(true)
        .overlay {
          if isComing {
            ProgressView()
              .controlSize(.small)
              .accessibilityHidden(true)
          }
        }
    }
  }
}

#if DEBUG
  #Preview("Where a code was, and one on its way, light and dark") {
    LightAndDark {
      HStack(spacing: Spacing.xl) {
        QRCodeGhost()
        QRCodeGhost(isComing: true)
      }
      .padding(Spacing.xl)
      .background(PreviewStates.windowGround)
    }
  }
#endif
