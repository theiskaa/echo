import SwiftUI

/// A paired Mac's page in Settings on iOS: its icon and name, with Edit…, which opens the Mac's own editor of them as
/// the Mac does, in a popover by the button, which a phone shows as a sheet; where it is reached; how fingers point on
/// it, the way chosen for every Mac or one of its own; and Forget This Mac, in red, which asks first, as the Mac's
/// Settings does.
struct MobileMacPage: View {
  let mac: RememberedMac
  let state: MobileMacsSettingsState
  let send: (MobileEvent) -> Void
  // The Mac whose Forget was tapped, while its question is up.
  @State private var forgetting: RememberedMac?

  var body: some View {
    SheetPage(title: mac.name) {
      FormGroup(look: .page) {
        FormRow(symbol: mac.symbol, title: mac.name) {
          Button(state.edit) { send(.editMac(mac.id)) }
            .buttonStyle(.capsule(.quiet, .small))
            .macEditor(state.editor, for: .mac(mac.id), at: .onPage, arrowEdge: .top) {
              send(.settings(.editor($0)))
            }
        }
        FormRow(title: state.address) {
          Text(mac.detail)
            .font(Typography.rowValue)
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .truncationMode(.middle)
        }
      }
      if let pointing = state.pointing[mac.id] {
        FormGroup(footnote: state.pointingFootnote, look: .page, tiles: false) {
          MenuRow(row: pointing) { send(.macPointing(mac.id, $0)) }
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
