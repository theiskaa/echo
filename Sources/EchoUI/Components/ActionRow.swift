import SwiftUI

/// A ``FormRow`` that does something for its page, as a list's row on iOS does: its symbol and its words in the accent,
/// or in red for what can't be undone. The whole row takes the tap, and is lit while pressed, out to the group's
/// sides.
struct ActionRow: View {
  var symbol: String?
  let title: String
  /// Whether it does what can't be undone.
  var isDestructive = false
  let action: () -> Void

  var body: some View {
    Button(role: isDestructive ? .destructive : nil, action: action) {
      FormRow(symbol: symbol, title: title) {}
        .foregroundStyle(isDestructive ? Palette.destructive : Color.accentColor)
        .contentShape(Rectangle())
    }
    .buttonStyle(RowButtonStyle(isLit: false, radius: .zero))
  }
}

#if DEBUG
  #Preview("Adding, and what can't be undone, light and dark") {
    let macs = PreviewStates.mobileSettings.macs
    HStack(alignment: .top, spacing: 0) {
      ForEach([ColorScheme.light, .dark], id: \.self) { scheme in
        VStack(spacing: Spacing.l) {
          FormGroup(look: .sheet) {
            ActionRow(symbol: "plus", title: macs.add) {}
          }
          FormGroup(look: .sheet) {
            ActionRow(title: macs.forgetMac, isDestructive: true) {}
          }
        }
        .padding(SettingsLayout.columnInset)
        .frame(width: SettingsLayout.column)
        .background(Palette.page)
        .environment(\.colorScheme, scheme)
      }
    }
  }
#endif
