import SwiftUI

/// Settings on iOS, in a sheet over the window: this device's name; the keyboard's part, one page for the iPad and the
/// phone alike, with when the keys row shows and its haptics, how held keys repeat, and the hardware keyboard's
/// control shortcut and switches; and the Macs it opens, each with Forget, which asks first. The keyboard's part
/// stands in the sheet's one column, as groups like the rest, rather than on a page of its own, so every choice is a
/// scroll away and Done always closes it all. A bar with the title
/// and Done, and under it one column on the page's ground. The view asks for the height of the column, so a sheet
/// sized to what it holds is as tall as it is from the moment it shows, and the column scrolls under the bar only when
/// it is taller than its room, as when the person's text is large or the keyboard is up. It is iOS's own because it
/// is a sheet: the Mac's Settings is a window with a sidebar and a page for each section. Its groups, its rows, the
/// shortcut's card, its list of Macs and Forget's question are the Mac's; the card's recorder is the view given, which
/// takes the next key typed while the card waits.
struct MobileSettingsView<Recorder: View>: View {
  let state: MobileSettingsState
  let send: (MobileEvent) -> Void
  @ViewBuilder let recorder: Recorder
  // The Mac Forget was tapped for, while its question is up.
  @State private var forgetting: RememberedMac?

  var body: some View {
    VStack(spacing: 0) {
      SheetBar(title: state.title, done: state.done) { send(.closeSettings) }
      ScrollView {
        VStack(alignment: .leading, spacing: SettingsLayout.partGap) {
          FormGroup(title: state.thisIPad, look: .page) {
            FormRow(title: state.name.label) {
              TextField(
                state.name.label,
                text: Binding(get: { state.name.text }, set: { send(.name($0)) }),
                prompt: Text(state.name.placeholder)
              )
              .rowField()
              .multilineTextAlignment(.trailing)
            }
          }
          keyboard(state.keyboard)
          MacList(list: state.macs, forget: state.forget, look: .page, addresses: true) { forgetting = $0 }
        }
        .padding(SettingsLayout.columnInset)
      }
      .scrollBounceBehavior(.basedOnSize)
    }
    .background(Palette.page)
    .forgetQuestion($forgetting, forget: state.forget) { send(.settings($0)) }
    .animation(Motion.strong(Motion.crossFade), value: state)
  }

  @ViewBuilder private func keyboard(_ keyboard: MobileKeyboardSettingsState) -> some View {
    FormGroup(title: keyboard.keys, footnote: keyboard.keysFootnote, look: .page) {
      MenuRow(row: keyboard.showKeys) { send(.showKeys($0)) }
      if let haptics = keyboard.haptics {
        SwitchRow(row: haptics) { send(.haptics($0)) }
      }
    }
    FormGroup(title: keyboard.keyRepeat, footnote: keyboard.repeatFootnote, look: .page) {
      SliderRow(row: keyboard.repeatDelay) { send(.repeatDelay($0)) }
      SliderRow(row: keyboard.repeatRate) { send(.repeatRate($0)) }
    }
    VStack(alignment: .leading, spacing: SettingsLayout.partGap) {
      VStack(alignment: .leading, spacing: Spacing.s) {
        FormTitle(title: keyboard.hardwareKeyboard, look: .page)
          .padding(.leading, FormLook.page.titleInset)
        ShortcutCard(state: state.shortcut, send: { send(.settings($0)) }) {
          recorder
        }
      }
      FormGroup(footnote: keyboard.hardwareFootnote, look: .page) {
        SwitchRow(row: keyboard.remaps) { send(.remaps($0)) }
        SwitchRow(row: keyboard.periodEscapes) { send(.periodEscapes($0)) }
      }
    }
  }
}

#if DEBUG
  #Preview("With a Mac") {
    MobileSettingsView(state: PreviewStates.mobileSettings) { _ in
    } recorder: {
      EmptyView()
    }
    .frame(width: SettingsLayout.column, height: SettingsLayout.size.height)
  }

  #Preview("No Macs, dark") {
    MobileSettingsView(state: PreviewStates.mobileSettingsNoMacs) { _ in
    } recorder: {
      EmptyView()
    }
    .frame(width: SettingsLayout.column, height: SettingsLayout.size.height)
    .preferredColorScheme(.dark)
  }
#endif
