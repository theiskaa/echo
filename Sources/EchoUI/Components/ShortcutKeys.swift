import SwiftUI

/// A shortcut drawn as real keys, one cap for each modifier and one for the key, as the keyboard has them; or, while
/// a new one is awaited, what to type, lit in the accent's soft tint. At its largest a plus stands between two keys.
/// VoiceOver reads it as one shortcut.
struct ShortcutKeys: View {
  /// The caps, such as ⌘ and Esc.
  let keys: [String]
  /// Whether it waits for a new shortcut.
  var isLit = false
  /// What VoiceOver reads for it, such as "⌘Esc".
  let label: String
  /// How large its keys are.
  var look = ShortcutKeysLook.large

  var body: some View {
    HStack(spacing: look.gap) {
      ForEach(Array(keys.enumerated()), id: \.offset) { index, key in
        if look.hasPlus && index > 0 {
          Image(systemName: "plus")
            .font(Typography.grandKeyPlus)
            .foregroundStyle(.tertiary)
        }
        cap(key)
      }
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(label)
    .animation(Motion.strong(Motion.crossFade), value: isLit)
  }

  // A symbol reads small beside a word at one size, so a cap of one character is set larger.
  private func cap(_ key: String) -> some View {
    Text(key)
      .font(key.count == 1 ? look.symbol : look.word)
      .padding(.horizontal, look.inset)
      .frame(minWidth: look.least, minHeight: look.height)
      .background {
        RoundedRectangle(cornerRadius: look.radius, style: .continuous)
          .fill(isLit ? Colors.accentSoft : look.face)
          .shadow(color: look.foot, radius: 0, y: look.edge)
      }
      .overlay {
        RoundedRectangle(cornerRadius: look.radius, style: .continuous)
          .strokeBorder(look.foot, lineWidth: ControlLayout.hairline)
      }
  }
}

#if DEBUG
  #Preview("⌘Esc, another, and waiting, at each size") {
    HStack(spacing: Spacing.xxl) {
      ForEach([ShortcutKeysLook.grand, .large, .small], id: \.self) { look in
        VStack(spacing: Spacing.l) {
          ForEach(
            [PreviewStates.settingsKeyboard, PreviewStates.settingsOwnShortcut, PreviewStates.settingsRecording],
            id: \.shortcut.spoken
          ) { page in
            ShortcutKeys(
              keys: page.shortcut.keys,
              isLit: page.shortcut.isRecording,
              label: page.shortcut.spoken,
              look: look
            )
          }
        }
      }
    }
    .padding(Spacing.xxl)
    .panelGround()
  }
#endif
