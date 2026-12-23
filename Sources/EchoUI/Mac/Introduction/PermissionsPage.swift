import SwiftUI

/// The middle of the introduction's Allow page on the Mac: this Mac, drawn, beside the permissions macOS asks for. The
/// drawing goes where there is no room for it.
struct PermissionsPage: View {
  let rows: [PermissionRowState]
  /// The row whose Allow… is the one to press.
  let next: String?
  let showsPointer: Bool
  let showsScreen: Bool
  let middle: IntroductionMiddle
  let send: (SettingsEvent) -> Void

  var body: some View {
    middle.halves {
      if middle.showsPicture {
        DrawnMac(width: macWidth, showsPointer: showsPointer, showsScreen: showsScreen)
          .padding(IntroductionLayout.cardInset)
          .frame(width: middle.half)
          .frame(maxHeight: .infinity)
          .introductionCard(ground: Colors.plate)
        VStack(spacing: IntroductionLayout.halvesGap) {
          cards
        }
        .frame(width: middle.half)
        .frame(minHeight: middle.halfHeight)
      } else {
        cards
      }
    }
    .fixedSize(horizontal: false, vertical: true)
  }

  private var cards: some View {
    ForEach(rows) { row in
      PermissionCard(row: row, isNext: row.id == next, isAlone: rows.count == 1, send: send)
    }
  }

  private var macWidth: CGFloat {
    min(IntroductionLayout.allowedMac, middle.half - IntroductionLayout.cardInset * 2)
  }
}

#if DEBUG
  #Preview("Shared, and only seeing, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        PermissionsPage(
          rows: Array(PreviewStates.introductionPermissions.prefix(2)),
          next: PreviewStates.introductionPermissions[0].id,
          showsPointer: false,
          showsScreen: false,
          middle: PreviewStates.introductionBox
        ) { _ in }
        PermissionsPage(
          rows: Array(PreviewStates.introductionPermissions.suffix(1)),
          next: nil,
          showsPointer: true,
          showsScreen: true,
          middle: PreviewStates.introductionBox
        ) { _ in }
      }
      .padding()
      .background(Colors.card)
    }
  }
#endif
