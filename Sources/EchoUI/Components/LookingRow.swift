import SwiftUI

/// The row in a Mac list's place while it is empty and a look is under way: Echo's mark swapping in a tile's place,
/// and that Echo is looking. It stands as a Mac's row does, or at the inset and height of the group it is in.
struct LookingRow: View {
  let title: String
  /// Its inset at each side.
  var inset = ControlLayout.macRowInset
  /// Its height, or the least it takes where rows grow with their words.
  var height = ControlLayout.macRow
  /// Whether its mark swaps: not where nobody sees it.
  var moves = true
  @Environment(\.isUnderIntroduction) private var isUnderIntroduction

  var body: some View {
    HStack(spacing: ControlLayout.macRowGap) {
      ConnectingMark(side: ControlLayout.tile, moves: moves && !isUnderIntroduction ? nil : false)
        // On glass the mark's secondary style resolves from a vibrant one, which its canvas can't draw, and it
        // vanishes; from a plain colour it draws.
        .foregroundStyle(Color.primary)
      Text(title)
        .font(Typography.small)
        .foregroundStyle(.secondary)
    }
    .padding(.horizontal, inset)
    .controlHeight(height)
    .accessibilityElement(children: .combine)
  }
}

#if DEBUG
  #Preview("Looking") {
    LookingRow(title: PreviewStates.panelLooking.lookingTitle)
      .frame(width: PanelLayout.width, alignment: .leading)
  }

  #Preview("In a group on a page, at its inset and height") {
    FormGroup(look: .page) {
      LookingRow(
        title: PreviewStates.panelLooking.lookingTitle,
        inset: FormLook.page.rowInset.leading,
        height: FormLook.page.rowHeight
      )
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .padding(Spacing.xl)
    .frame(width: SettingsLayout.formWidth)
    .background(Colors.page)
  }
#endif
