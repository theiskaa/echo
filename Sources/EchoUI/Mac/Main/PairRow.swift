import SwiftUI

/// "Pair…", the last of the sidebar's rows: a link in a dashed ring where a Mac's tile stands.
struct PairRow: View {
  let title: String
  let isSelected: Bool
  let choose: () -> Void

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
    }
  }
}

#if DEBUG
  @MainActor private func pairRows() -> some View {
    VStack(spacing: MainLayout.rowGap) {
      PairRow(title: "Pair…", isSelected: false) {}
      PairRow(title: "Pair…", isSelected: true) {}
    }
    .sampleSidebar()
  }

  #Preview("At rest and selected") {
    pairRows()
  }

  #Preview("At rest and selected, dark") {
    pairRows()
      .preferredColorScheme(.dark)
  }
#endif
