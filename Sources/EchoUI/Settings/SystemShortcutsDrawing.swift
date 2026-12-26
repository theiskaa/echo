import SwiftUI

/// The shortcuts that go to the other Mac while system shortcuts are sent, as small keys, each shortcut's keys close
/// together: ⌘ Space, ⌘ Tab, and ⌃ ↑ for Mission Control. A drawing on its switch's card, which VoiceOver passes by.
struct SystemShortcutsDrawing: View {
  /// Each shortcut's keys, one cap each.
  let shortcuts: [[String]]

  var body: some View {
    HStack(spacing: SettingsLayout.shortcutsGap) {
      ForEach(shortcuts, id: \.self) { keys in
        ShortcutKeys(keys: keys, label: keys.joined(), look: .small)
      }
    }
  }
}

#if DEBUG
  #Preview("⌘Space, ⌘Tab and Mission Control, light and dark") {
    LightAndDark {
      SystemShortcutsDrawing(shortcuts: PreviewStates.settingsKeyboard.systemShortcutKeys)
        .sampleOver(Colors.settingsPage)
    }
  }
#endif
