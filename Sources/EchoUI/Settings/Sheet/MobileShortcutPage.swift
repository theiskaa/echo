import SwiftUI

/// The control shortcut's page in Settings on iOS, from Keyboard: the shortcut's card, as the Mac's Keyboard has it,
/// where another is recorded. The card's recorder is the view given, which takes the next key typed while the card
/// waits.
struct MobileShortcutPage<Recorder: View>: View {
  let state: ShortcutCardState
  let title: String
  let send: (SettingsSheetEvent) -> Void
  @ViewBuilder let recorder: Recorder

  var body: some View {
    SheetPage(title: title) {
      ShortcutCard(state: state, send: { send(.settings($0)) }) {
        recorder
      }
    }
  }
}

#if DEBUG
  #Preview("⌘/, and recording, dark") {
    HStack(spacing: 0) {
      ForEach([PreviewStates.mobileSettings, PreviewStates.mobileSettingsRecording], id: \.path) { settings in
        NavigationStack {
          MobileShortcutPage(state: settings.keyboard.shortcut, title: settings.keyboard.shortcutPage) { _ in
          } recorder: {
            EmptyView()
          }
        }
        .frame(width: SettingsLayout.column, height: SettingsLayout.sheetHeight)
      }
    }
    .preferredColorScheme(.dark)
  }
#endif
