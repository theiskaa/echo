import SwiftUI

/// The Mac using this one, as a row under this Mac in the sidebar: its tile in the status colour, its name on up to two
/// lines, what it does here, and Stop; while it hears this Mac, a line under it says so, with the button that stops the
/// sound.
struct ThisMacPersonRow: View {
  let person: PanelPerson
  let send: (PanelEvent) -> Void
  @Environment(\.statusColor) private var status

  var body: some View {
    VStack(spacing: 0) {
      HStack(spacing: MainLayout.iconGap) {
        Tile(symbol: person.symbol, background: status.fill, foreground: status.ink)
        VStack(alignment: .leading, spacing: Typography.lineGap) {
          Text(person.name)
            .font(Typography.name)
            .lineLimit(2)
            .fixedSize(horizontal: false, vertical: true)
            .help(person.name)
          Text(person.doing)
            .font(Typography.caption)
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .help(person.detail)
            .accessibilityLabel(person.detail)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        Button(person.stop) { send(.stop) }
          .buttonStyle(.capsule)
      }
      .padding(.vertical, Spacing.xs)
      .frame(minHeight: MainLayout.rowHeight)
      if let hearing = person.hearing {
        HStack(spacing: MainLayout.iconGap) {
          Image(systemName: "speaker.wave.2.fill")
            .frame(width: ControlLayout.tile)
            .accessibilityHidden(true)
          Text(hearing)
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
          Button {
            send(.stopSound)
          } label: {
            Image(systemName: "speaker.slash.fill")
          }
          .buttonStyle(.circle(.plain, .small))
          .help(person.stopSound)
          .accessibilityLabel(person.stopSound)
        }
        .font(Typography.caption)
        .foregroundStyle(.secondary)
        .padding(.bottom, Spacing.s)
      }
    }
    .padding(.horizontal, MainLayout.rowInset)
  }
}

#if DEBUG
  #Preview("Controlling, and hearing this Mac, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        ForEach([PreviewStates.panelInUse, PreviewStates.panelHearing], id: \.person?.hearing) { panel in
          if let person = panel.person {
            ThisMacPersonRow(person: person) { _ in }
          }
        }
      }
      .sampleSidebar()
    }
  }
#endif
