import SwiftUI

/// The Mac using this one, tinted in the status colour, with Stop; while it hears this Mac, a line under it says so,
/// with Stop Sound.
struct PanelPersonRow: View {
  let person: PanelPerson
  let send: (PanelEvent) -> Void
  @Environment(\.statusColor) private var status

  var body: some View {
    VStack(alignment: .leading, spacing: PanelLayout.rowGap) {
      HStack(spacing: PanelLayout.rowGap) {
        Tile(symbol: person.symbol, background: status.fill, foreground: status.ink)
        VStack(alignment: .leading, spacing: Typography.lineGap) {
          Text(person.name)
            .font(Typography.name)
          Text(person.detail)
            .font(Typography.caption)
        }
        Spacer(minLength: 0)
        Button(person.stop) { send(.stop) }
          .buttonStyle(.capsule)
      }
      if let hearing = person.hearing {
        HStack(spacing: PanelLayout.rowGap) {
          Image(systemName: "speaker.wave.2.fill")
            .frame(width: ControlLayout.tile)
            .accessibilityHidden(true)
          Text(hearing)
            .frame(maxWidth: .infinity, alignment: .leading)
          Button(person.stopSound) { send(.stopSound) }
            .buttonStyle(.capsule(.plain, .small))
        }
        .font(Typography.caption)
        .foregroundStyle(Colors.secondaryLabel)
        .transition(.opacity)
      }
    }
    .padding(PanelLayout.rowPadding)
    .background(status.soft, in: RoundedRectangle(cornerRadius: Radius.row))
    .animation(Motion.strong(Motion.crossFade), value: person.hearing)
  }
}

#if DEBUG
  #Preview("Controlling, dark") {
    if let person = PreviewStates.panelInUse.person {
      PanelPersonRow(person: person) { _ in }
        .samplePanelRow()
        .preferredColorScheme(.dark)
    }
  }

  #Preview("Hearing this Mac, with Stop Sound") {
    if let person = PreviewStates.panelHearing.person {
      PanelPersonRow(person: person) { _ in }
        .samplePanelRow()
    }
  }

  #Preview("Hearing this Mac, with Stop Sound, dark") {
    if let person = PreviewStates.panelHearing.person {
      PanelPersonRow(person: person) { _ in }
        .samplePanelRow()
        .preferredColorScheme(.dark)
    }
  }
#endif
