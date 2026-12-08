import SwiftUI

/// The middle of the bar over a visit on the iPad: the Mac's name, and where it stands with its dot.
struct StageBar: View {
  let bar: HeaderState

  var body: some View {
    HStack(spacing: MainLayout.headerGap) {
      Text(bar.name)
        .font(Typography.headline)
      HStack(spacing: ControlLayout.dotGap) {
        if let dot = bar.dot {
          StateDot(color: dot.color)
        }
        Text(bar.status)
          .font(Typography.small)
          .foregroundStyle(.secondary)
      }
    }
    .lineLimit(1)
    .accessibilityElement(children: .combine)
    .accessibilityAddTraits(.isHeader)
  }
}

#if DEBUG
  #Preview("Connecting and watching") {
    VStack(spacing: Spacing.l) {
      StageBar(bar: PreviewStates.headerConnecting)
      StageBar(bar: PreviewStates.headerOnStage)
    }
    .padding(Spacing.l)
    .background(Palette.card)
  }
#endif
