import SwiftUI

/// A list of Macs as a group on a sheet's page, as iOS's Settings have it: a row for each Mac, as the view given draws
/// it; what the list says when it has none; the rows given for its foot, as the one that adds to it; and what it means,
/// under it.
struct MacList<Row: View, Foot: View>: View {
  let list: MacListState
  /// A Mac's row.
  @ViewBuilder let row: (RememberedMac) -> Row
  /// The rows after the Macs, in the same group.
  @ViewBuilder let foot: () -> Foot

  var body: some View {
    FormGroup(title: list.title, footnote: list.footnote, look: .sheet) {
      if list.macs.isEmpty {
        NoteRow(text: list.empty)
      }
      ForEach(list.macs) { mac in
        row(mac)
      }
      foot()
    }
  }
}

#if DEBUG
  #Preview("With a Mac, and empty") {
    VStack(spacing: Spacing.l) {
      ForEach([PreviewStates.settingsMacs.allowed, PreviewStates.settingsNoMacs.allowed], id: \.macs.count) { list in
        MacList(list: list) { mac in
          FormRow(symbol: mac.symbol, isDevice: true, title: mac.name, detail: mac.detail) {}
        } foot: {
        }
      }
    }
    .padding()
    .frame(width: SettingsLayout.column)
    .background(Colors.groundRecessed)
  }
#endif
