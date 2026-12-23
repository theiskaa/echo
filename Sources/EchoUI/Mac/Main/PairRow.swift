import SwiftUI

/// "Pair…", the row after the person's own Macs: a link in a dashed ring where a Mac's tile stands, faded while it
/// can't be pressed.
struct PairRow: View {
  let title: String
  let isSelected: Bool
  let choose: () -> Void
  @Environment(\.isEnabled) private var isEnabled

  var body: some View {
    SidebarRow(isSelected: isSelected, choose: choose) {
      HStack(spacing: MainLayout.iconGap) {
        Image(systemName: "link")
          .font(.system(size: MainLayout.pairGlyph, weight: .semibold))
          .frame(width: ControlLayout.tile, height: ControlLayout.tile)
          .overlay {
            Circle()
              .strokeBorder(
                Colors.pairRing,
                style: StrokeStyle(lineWidth: MainLayout.pairRing, dash: MainLayout.pairDash)
              )
          }
          .accessibilityHidden(true)
        Text(title)
          .font(Typography.name)
      }
      .foregroundStyle(.secondary)
      .opacity(isEnabled ? 1 : ControlLayout.disabled)
    }
  }
}

#if DEBUG
  #Preview("At rest, selected and out of use, light and dark") {
    LightAndDark {
      VStack(spacing: MainLayout.rowGap) {
        PairRow(title: "Pair…", isSelected: false) {}
        PairRow(title: "Pair…", isSelected: true) {}
        PairRow(title: "Pair…", isSelected: false) {}
          .disabled(true)
      }
      .sampleSidebar()
    }
  }
#endif
