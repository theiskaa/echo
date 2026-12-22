import SwiftUI

/// Keyboard in Settings on iOS, one page for every device, in three groups of plain rows, what is used by hand first.
/// Keys: the way to Customize Keys, when the keys row shows and whether its keys play haptics. Typing: Zoom to Type and
/// Line Typing. With a keyboard attached: the control shortcut, which opens its page, the switches for ⌥Tab and ⌥Space
/// and for ⌘. as Esc, and the key that makes a trackpad's swipe the Mac's. Each switch says what it does in one line.
struct MobileKeyboardPage: View {
  let state: MobileKeyboardSettingsState
  let title: String
  let send: (SettingsSheetEvent) -> Void

  var body: some View {
    SheetPage(title: title) {
      FormGroup(title: state.keys, footnote: state.keysFootnote, look: .sheet, rowsLead: .nothing) {
        PageLink(page: MobileSettingsPage.customizeKeys, title: state.customize)
        MenuRow(row: state.showKeys) { send(.showKeys($0)) }
        if let haptics = state.haptics {
          SwitchRow(row: haptics) { send(.haptics($0)) }
        }
      }
      FormGroup(title: state.typing, look: .sheet, rowsLead: .nothing) {
        SwitchRow(row: state.zoomToType) { send(.zoomToType($0)) }
        SwitchRow(row: state.lineTyping) { send(.lineTyping($0)) }
      }
      FormGroup(title: state.hardwareKeyboard, footnote: state.hardwareFootnote, look: .sheet, rowsLead: .nothing) {
        PageLink(page: MobileSettingsPage.controlShortcut, title: state.shortcut.title, value: state.shortcutShown)
        SwitchRow(row: state.remaps) { send(.remaps($0)) }
        SwitchRow(row: state.periodEscapes) { send(.periodEscapes($0)) }
        MenuRow(row: state.swipeKey) { send(.swipeKey($0)) }
      }
    }
    .animation(Motion.strong(Motion.crossFade), value: state)
  }
}

#if DEBUG
  #Preview("Keys, typing and an attached keyboard, light and dark") {
    LightAndDark {
      NavigationStack {
        MobileKeyboardPage(state: PreviewStates.mobileSettings.keyboard, title: "Keyboard") { _ in }
      }
      .frame(width: SettingsLayout.column, height: SettingsLayout.size.height)
    }
  }
#endif
