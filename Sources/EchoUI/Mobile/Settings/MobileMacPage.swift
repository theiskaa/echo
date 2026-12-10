import SwiftUI

/// A paired Mac's page in Settings on iOS: its icon and name, where it is reached, and Forget This Mac, in red, which
/// asks first, as the Mac's Settings does.
struct MobileMacPage: View {
  let mac: RememberedMac
  let state: MobileMacsSettingsState
  let send: (MobileEvent) -> Void
  // The Mac whose Forget was tapped, while its question is up.
  @State private var forgetting: RememberedMac?

  var body: some View {
    SheetPage(title: mac.name) {
      FormGroup(look: .page) {
        FormRow(symbol: mac.symbol, title: mac.name) {}
        FormRow(title: state.address) {
          Text(mac.detail)
            .font(Typography.rowValue)
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .truncationMode(.middle)
        }
      }
      FormGroup(look: .page) {
        Button(role: .destructive) {
          forgetting = mac
        } label: {
          FormRow(title: state.forgetMac) {}
            .foregroundStyle(Palette.destructive)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowButtonStyle(isLit: false, radius: .zero))
      }
    }
    .forgetQuestion($forgetting, forget: state.forget) { send(.settings($0)) }
  }
}

#if DEBUG
  #Preview("isswork, light and dark") {
    HStack(spacing: 0) {
      ForEach([ColorScheme.light, .dark], id: \.self) { scheme in
        NavigationStack {
          if let mac = PreviewStates.mobileSettings.macs.list.macs.first {
            MobileMacPage(mac: mac, state: PreviewStates.mobileSettings.macs) { _ in }
          }
        }
        .frame(width: SettingsLayout.column, height: SettingsLayout.size.height)
        .environment(\.colorScheme, scheme)
      }
    }
  }
#endif
