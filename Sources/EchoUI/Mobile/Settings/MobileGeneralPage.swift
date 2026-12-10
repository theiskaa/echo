import SwiftUI

/// General in Settings on iOS: this device's name as the Macs see it, in a field at the end of its row, with who sees
/// it under the group.
struct MobileGeneralPage: View {
  let state: MobileGeneralSettingsState
  let title: String
  let send: (MobileEvent) -> Void

  var body: some View {
    SheetPage(title: title) {
      FormGroup(title: state.thisDevice, footnote: state.footnote, look: .sheet) {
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
    }
  }
}

#if DEBUG
  #Preview("This iPad's name, light and dark") {
    HStack(spacing: 0) {
      ForEach([ColorScheme.light, .dark], id: \.self) { scheme in
        NavigationStack {
          MobileGeneralPage(state: PreviewStates.mobileSettings.general, title: "General") { _ in }
        }
        .frame(width: SettingsLayout.column, height: SettingsLayout.size.height)
        .environment(\.colorScheme, scheme)
      }
    }
  }
#endif
