import SwiftUI

/// The card the page for adding a Mac on iOS opens with: a drawing of a Mac showing its code and a phone scanning it,
/// what to do on the Mac, what happens then, and Scan Code, blue and as wide as the card. Where Echo can't use the
/// camera, why stands in the button's place, with Open Settings where the person can change that.
struct ScanHero: View {
  let hero: ScanHeroState
  let send: (MobileEvent) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: Spacing.l) {
      ScanFigure()
      VStack(alignment: .leading, spacing: Spacing.xs) {
        Text(hero.lead)
          .font(Typography.headline)
        Text(hero.detail)
          .font(Typography.small)
          .foregroundStyle(.secondary)
      }
      .fixedSize(horizontal: false, vertical: true)
      .padding(.horizontal, Spacing.xs)
      if let note = hero.note {
        NoteRow(text: note, action: hero.openSettings.map { FormAction(title: $0) { send(.openSystemSettings) } })
          .environment(\.formLook, .window)
      } else {
        Button {
          send(.scan(.open))
        } label: {
          Label(hero.scan, systemImage: "qrcode.viewfinder")
        }
        .buttonStyle(.capsule(.primary, .page, fills: true))
      }
    }
    .multilineTextAlignment(.leading)
    .padding(ScanLayout.heroInset)
    .background(Palette.listCard, in: RoundedRectangle(cornerRadius: ScanLayout.heroCorner))
  }
}

#if DEBUG
  #Preview("Scan Code, and the camera refused, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        ScanHero(hero: PreviewStates.scanHero) { _ in }
        ScanHero(hero: PreviewStates.addMacScanDenied.scan ?? PreviewStates.scanHero) { _ in }
      }
      .frame(width: PreviewStates.phoneWidth)
      .padding()
      .background(Palette.listGround)
    }
  }
#endif
