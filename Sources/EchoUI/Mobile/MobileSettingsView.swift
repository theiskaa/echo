import SwiftUI

/// The iPad's Settings, over its window: this iPad's name, and the Macs it opens, each with Forget, which asks first.
struct MobileSettingsView: View {
  let state: MobileSettingsState
  let send: (MobileEvent) -> Void
  // The Mac Forget was tapped for, while its question is up.
  @State private var forgetting: RememberedMac?

  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(alignment: .leading, spacing: SettingsLayout.partGap) {
          FormGroup(title: state.thisIPad, look: .card) {
            FormRow(title: state.name.label) {
              TextField(
                state.name.label,
                text: Binding(get: { state.name.text }, set: { send(.name($0)) }),
                prompt: Text(state.name.placeholder)
              )
              .autocorrectionDisabled()
              .multilineTextAlignment(.trailing)
            }
          }
          MacList(list: state.macs, forget: state.forget) { forgetting = $0 }
        }
        .padding(SettingsLayout.columnInset)
      }
      .background(Palette.card)
      .navigationTitle(state.title)
      .toolbar {
        ToolbarItem(placement: .confirmationAction) {
          Button(state.done) { send(.closeSettings) }
        }
      }
      .forgetQuestion($forgetting, forget: state.forget) { send(.settings($0)) }
      .animation(Motion.strong(Motion.crossFade), value: state)
    }
  }
}

#if DEBUG
  #Preview("With a Mac") {
    MobileSettingsView(state: PreviewStates.mobileSettings) { _ in }
      .frame(width: SettingsLayout.column, height: SettingsLayout.size.height)
  }

  #Preview("No Macs, dark") {
    MobileSettingsView(state: PreviewStates.mobileSettingsNoMacs) { _ in }
      .frame(width: SettingsLayout.column, height: SettingsLayout.size.height)
      .preferredColorScheme(.dark)
  }
#endif
