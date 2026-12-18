import SwiftUI

/// Keyboard in Settings on iOS, one page for every device: the control shortcut first on the Mac's card, as the Mac's
/// Keyboard has it; then the way to Customize Keys, when the keys row shows and whether its keys play haptics; Zoom to
/// Type and Line Typing, in a group of their own; and, under Hardware Keyboard, the switches for ⌥Tab and ⌥Space and
/// for ⌘. as Esc, and the key that makes a trackpad's swipe the Mac's. Every row has its tile, as the Mac's rows do,
/// and each group its note under it. The card's recorder is the view given, which takes the next key typed while the
/// card waits.
struct MobileKeyboardPage<Recorder: View>: View {
  let state: MobileKeyboardSettingsState
  let title: String
  let send: (SettingsSheetEvent) -> Void
  @ViewBuilder let recorder: Recorder

  var body: some View {
    SheetPage(title: title) {
      ShortcutCard(state: state.shortcut, send: { send(.settings($0)) }) {
        recorder
      }
      FormGroup(title: state.keys, footnote: state.keysFootnote, look: .sheet) {
        PageLink(
          page: MobileSettingsPage.customizeKeys,
          symbol: SettingsRowSymbols.customizeKeys,
          title: state.customize
        )
        MenuRow(row: state.showKeys) { send(.showKeys($0)) }
        if let haptics = state.haptics {
          SwitchRow(row: haptics) { send(.haptics($0)) }
        }
      }
      FormGroup(look: .sheet) {
        SwitchRow(row: state.zoomToType) { send(.zoomToType($0)) }
        SwitchRow(row: state.lineTyping) { send(.lineTyping($0)) }
      }
      FormGroup(title: state.hardwareKeyboard, footnote: state.hardwareFootnote, look: .sheet) {
        SwitchRow(row: state.remaps) { send(.remaps($0)) }
        SwitchRow(row: state.periodEscapes) { send(.periodEscapes($0)) }
        MenuRow(row: state.swipeKey) { send(.swipeKey($0)) }
      }
    }
    .animation(Motion.strong(Motion.crossFade), value: state)
  }
}

#if DEBUG
  #Preview("Keys and the hardware keyboard") {
    NavigationStack {
      MobileKeyboardPage(state: PreviewStates.mobileSettings.keyboard, title: "Keyboard") { _ in
      } recorder: {
        EmptyView()
      }
    }
    .frame(width: SettingsLayout.column, height: SettingsLayout.size.height)
  }

  #Preview("Recording a shortcut, dark") {
    NavigationStack {
      MobileKeyboardPage(state: PreviewStates.mobileSettingsRecording.keyboard, title: "Keyboard") { _ in
      } recorder: {
        EmptyView()
      }
    }
    .frame(width: SettingsLayout.column, height: SettingsLayout.size.height)
    .preferredColorScheme(.dark)
  }
#endif
