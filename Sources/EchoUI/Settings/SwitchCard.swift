import SwiftUI

/// A switch as a card of its own on a page of the Mac's Settings, one of two side by side: a small drawing of what it
/// does on the page's ground, then its name and what it is for beside the system's own switch, and under those, past a
/// line, what it waits for, if anything, with the step that fixes it.
struct SwitchCard<Drawing: View>: View {
  let row: SwitchRowState
  /// What the switch waits for while it is on; nil while nothing is wrong.
  var problem: WarningRowState?
  let send: (SettingsEvent) -> Void
  let set: (Bool) -> Void
  @ViewBuilder let drawing: Drawing

  var body: some View {
    VStack(spacing: .zero) {
      VStack(alignment: .leading, spacing: SettingsLayout.cardPartGap) {
        drawing
          .frame(maxWidth: .infinity)
          .frame(height: SettingsLayout.cardPicture)
          .settingsInset()
          .accessibilityHidden(true)
        HStack(alignment: .top, spacing: SettingsLayout.rowGap) {
          // Left to the switch, which says them itself, so VoiceOver comes to them once.
          CardWords(title: row.title, detail: row.detail)
            .accessibilityHidden(true)
          Spacer(minLength: .zero)
          Toggle(row.title, isOn: Binding(get: { row.isOn }, set: { set($0) }))
            .toggleStyle(.switch)
            .controlSize(.small)
            .labelsHidden()
            .rowSpoken(row.title, detail: row.detail)
            .disabled(!row.isEnabled)
        }
      }
      .padding(SettingsLayout.cardInset)
      if let problem {
        VStack(spacing: .zero) {
          Divider()
            .padding(.horizontal, SettingsLayout.cardInset)
          WarningRow(row: problem, send: send)
            .padding(.horizontal, SettingsLayout.cardInset - SettingsLayout.problemInset.leading)
        }
        .problemTransition()
      }
    }
    .settingsCard(inset: .zero)
    .accessibilityElement(children: .contain)
  }
}

#if DEBUG
  #Preview("System shortcuts, on and waiting for Accessibility, light and dark") {
    LightAndDark(alignment: .top) {
      HStack(alignment: .top, spacing: SettingsLayout.cardGap) {
        ForEach(
          [PreviewStates.settingsKeyboard, PreviewStates.settingsShortcutsOff],
          id: \.systemShortcutsProblem?.text
        ) { page in
          SwitchCard(row: page.systemShortcuts, problem: page.systemShortcutsProblem) { _ in
          } set: { _ in
          } drawing: {
            SystemShortcutsDrawing(shortcuts: page.systemShortcutKeys)
          }
        }
      }
      .fixedSize(horizontal: false, vertical: true)
      .sampleSettings()
    }
  }
#endif
