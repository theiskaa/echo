import SwiftUI

/// The Mac using this one, tinted blue, with Stop, and what this Mac can't give it under its detail; while it hears
/// this Mac, a line under it says so, with Stop Sound.
struct PanelPersonRow: View {
  let person: PanelPerson
  let send: (PanelEvent) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: PanelLayout.rowGap) {
      HStack(spacing: PanelLayout.rowGap) {
        Tile(symbol: person.symbol, background: .accentColor, foreground: Palette.onAccent)
        VStack(alignment: .leading, spacing: Typography.lineGap) {
          Text(person.name)
            .font(Typography.name)
          Text(person.detail)
            .font(Typography.caption)
          if let fix = person.fix {
            Text(fix)
              .font(Typography.caption)
              .lineSpacing(Typography.captionLeading)
              .foregroundStyle(.secondary)
              .fixedSize(horizontal: false, vertical: true)
          }
        }
        Spacer(minLength: 0)
        Button(person.stop) { send(.stop) }
          .buttonStyle(.capsule)
      }
      if let hearing = person.hearing {
        HStack(spacing: Spacing.s) {
          Label(hearing, systemImage: "speaker.wave.2.fill")
            .font(Typography.caption)
            .foregroundStyle(.secondary)
          Spacer(minLength: 0)
          Button(person.stopSound) { send(.stopSound) }
            .buttonStyle(.capsule(.plain, .small))
        }
        .transition(.opacity)
      }
    }
    .padding(PanelLayout.rowPadding)
    .background(Palette.accentSoft, in: RoundedRectangle(cornerRadius: Radius.row))
    .animation(Motion.strong(Motion.crossFade), value: person.hearing)
  }
}

#if DEBUG
  #Preview("Controlling, dark") {
    if let person = PreviewStates.panelInUse.person {
      PanelPersonRow(person: person) { _ in }
        .frame(width: PanelLayout.width)
        .padding()
        .preferredColorScheme(.dark)
    }
  }

  #Preview("Watching only, with the fix") {
    if let person = PreviewStates.panelWatchingOnly.person {
      PanelPersonRow(person: person) { _ in }
        .frame(width: PanelLayout.width)
        .padding()
    }
  }

  #Preview("Watching only, with the fix, dark") {
    if let person = PreviewStates.panelWatchingOnly.person {
      PanelPersonRow(person: person) { _ in }
        .frame(width: PanelLayout.width)
        .padding()
        .preferredColorScheme(.dark)
    }
  }

  #Preview("Hearing this Mac, with Stop Sound") {
    if let person = PreviewStates.panelHearing.person {
      PanelPersonRow(person: person) { _ in }
        .frame(width: PanelLayout.width)
        .padding()
    }
  }

  #Preview("Hearing this Mac, with Stop Sound, dark") {
    if let person = PreviewStates.panelHearing.person {
      PanelPersonRow(person: person) { _ in }
        .frame(width: PanelLayout.width)
        .padding()
        .preferredColorScheme(.dark)
    }
  }
#endif
