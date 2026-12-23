import SwiftUI

/// The middle of the introduction's Allow page on the Mac: the permissions macOS asks for, each a card. Beside each
/// other, or alone, a card has a whole half and its parts in the middle; in a narrow window they are rows.
struct PermissionsPage: View {
  let rows: [PermissionRowState]
  /// The row whose Allow… is the one to press.
  let next: String?
  let middle: IntroductionMiddle
  let send: (SettingsEvent) -> Void

  var body: some View {
    middle.halves {
      ForEach(rows) { row in
        PermissionCard(row: row, isNext: row.id == next, isWhole: middle.isSplit || rows.count == 1, send: send)
          .frame(width: rows.count == 1 ? middle.width : middle.half)
          .frame(minHeight: middle.halfHeight)
      }
    }
    .fixedSize(horizontal: false, vertical: true)
  }
}

#if DEBUG
  #Preview("Shared, and only seeing, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        PermissionsPage(
          rows: Array(PreviewStates.introductionPermissions.prefix(2)),
          next: PreviewStates.introductionPermissions[0].id,
          middle: PreviewStates.introductionBox
        ) { _ in }
        PermissionsPage(
          rows: Array(PreviewStates.introductionPermissions.suffix(1)),
          next: nil,
          middle: PreviewStates.introductionBox
        ) { _ in }
      }
      .padding()
      .background(Colors.card)
    }
  }
#endif
