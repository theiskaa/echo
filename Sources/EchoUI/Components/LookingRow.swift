import SwiftUI

/// The row in a Mac list's place while it is empty and a look is under way: Echo's mark swapping in a tile's place,
/// and that Echo is looking. It stands as a Mac's row does.
struct LookingRow: View {
  let title: String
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
        .foregroundStyle(Colors.secondaryLabel)
    }
    .padding(.horizontal, ControlLayout.macRowInset)
    .controlHeight(ControlLayout.macRow)
    .accessibilityElement(children: .combine)
  }
}

#if DEBUG
  #Preview("Looking") {
    LookingRow(title: PreviewStates.panelLooking.lookingTitle)
      .frame(width: PanelLayout.width, alignment: .leading)
  }
#endif
