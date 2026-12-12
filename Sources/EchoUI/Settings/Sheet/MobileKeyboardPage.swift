import SwiftUI

/// Keyboard in Settings on iOS, one page for every device: the way to Customize Keys, when the keys row shows and
/// whether its keys play haptics; how held keys repeat, each a stepper with the value it stands at; and, under
/// Hardware Keyboard, the control shortcut on the Mac's card, then the switches for ⌥Tab and ⌥Space and for ⌘. as
/// Esc, and the key that makes a trackpad's swipe the Mac's. Each group has its note under it. The card's recorder is
/// the view given, which takes the next key typed while the card waits.
struct MobileKeyboardPage<Recorder: View>: View {
  let state: MobileKeyboardSettingsState
  let title: String
  let send: (MobileEvent) -> Void
  @ViewBuilder let recorder: Recorder

  var body: some View {
    SheetPage(title: title) {
      FormGroup(title: state.keys, footnote: state.keysFootnote, look: .sheet, rowsLead: .nothing) {
        PageLink(page: MobileSettingsPage.customizeKeys, title: state.customize)
        MenuRow(row: state.showKeys) { send(.showKeys($0)) }
        if let haptics = state.haptics {
          SwitchRow(row: haptics) { send(.haptics($0)) }
        }
      }
      FormGroup(title: state.keyRepeat, footnote: state.repeatFootnote, look: .sheet, rowsLead: .nothing) {
        StepperRow(row: state.repeatDelay) { send(.repeatDelay($0)) }
        StepperRow(row: state.repeatRate) { send(.repeatRate($0)) }
      }
      VStack(alignment: .leading, spacing: SettingsLayout.partGap) {
        VStack(alignment: .leading, spacing: Spacing.s) {
          FormTitle(title: state.hardwareKeyboard, look: .sheet)
            .padding(.leading, FormLook.sheet.titleInset)
          ShortcutCard(state: state.shortcut, send: { send(.settings($0)) }) {
            recorder
          }
        }
        FormGroup(footnote: state.hardwareFootnote, look: .sheet, rowsLead: .nothing) {
          SwitchRow(row: state.remaps) { send(.remaps($0)) }
          SwitchRow(row: state.periodEscapes) { send(.periodEscapes($0)) }
          MenuRow(row: state.swipeKey) { send(.swipeKey($0)) }
        }
      }
    }
    .animation(Motion.strong(Motion.crossFade), value: state)
  }
}

#if DEBUG
  #Preview("Keys, key repeat and the hardware keyboard") {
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
