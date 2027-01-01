import SwiftUI

/// The card that rises from the foot of the scan sheet after a read: the Mac just scanned and this device with dots
/// between them, where the visit stands, what the Mac asks once it has the code, a spinner that says to VoiceOver whom
/// Echo waits for, and Cancel, which withdraws the request, as Esc on a keyboard does.
struct ScanWaitCard: View {
  let wait: ScanWaitState
  let cancel: () -> Void

  var body: some View {
    VStack(spacing: Spacing.l) {
      HStack(spacing: Spacing.m) {
        device(wait.mac)
        HStack(spacing: Spacing.xs) {
          ForEach(0..<MainLayout.ringCount, id: \.self) { _ in
            StateDot(color: Colors.resting, side: ScanLayout.dot)
          }
        }
        device(wait.device)
      }
      .accessibilityHidden(true)
      VStack(spacing: Spacing.xs) {
        Text(wait.title)
          .font(Typography.stateTitle)
          .accessibilityAddTraits(.isHeader)
        if let detail = wait.detail {
          Text(detail)
            .font(Typography.small)
            .foregroundStyle(Colors.secondaryLabel)
            .transition(.opacity)
        }
      }
      .fixedSize(horizontal: false, vertical: true)
      ProgressView()
        .accessibilityLabel(wait.waiting)
      Button(wait.cancel, action: cancel)
        .buttonStyle(.capsule(.secondary, .large, fills: true))
        .keyboardShortcut(.cancelAction)
    }
    .multilineTextAlignment(.center)
    .padding(Spacing.xl)
    .frame(maxWidth: SheetLayout.column)
    // The shadow is the card's own shape's: on the whole, each word casts one too.
    .background {
      RoundedRectangle(cornerRadius: ScanLayout.cardCorner)
        .fill(Colors.listCard)
        .elevation(.raised)
    }
    .padding(ScanLayout.cardInset)
  }

  private func device(_ symbol: String) -> some View {
    Tile(
      symbol: symbol,
      side: ScanLayout.device,
      iconSize: ScanLayout.deviceIcon,
      shape: .square,
      corner: ScanLayout.deviceCorner
    )
  }
}

#if DEBUG
  #Preview("Connecting, then waiting for Allow, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        ScanWaitCard(wait: PreviewStates.scanConnecting) {}
        ScanWaitCard(wait: PreviewStates.scanAllow) {}
      }
      .frame(width: PreviewStates.phoneWidth)
      .background(Colors.listGround)
    }
  }
#endif
