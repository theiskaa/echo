import SwiftUI

/// A ``FormRow`` that does something for its page, as a list's row on iOS does: its symbol and its words in the accent,
/// in red for what can't be undone, or in the label's colour on a page that keeps the accent for what is chosen. Its
/// symbol may stand on a device's round tile, so a row that adds to a list of devices wears the tile its rows do. The
/// whole row takes the tap, and is lit while pressed, out to the group's sides.
struct ActionRow: View {
  var symbol: String?
  /// Whether its symbol stands on a device's round tile, as the rows of a list of Macs it adds to.
  var isDevice = false
  let title: String
  /// Whether it does what can't be undone.
  var isDestructive = false
  /// Whether its words are in the label's colour, where the page keeps the accent for what is chosen and what is on.
  var isPlain = false
  let action: () -> Void

  var body: some View {
    Button(role: isDestructive ? .destructive : nil, action: action) {
      FormRow(symbol: symbol, isDevice: isDevice, title: title) {}
        .foregroundStyle(isDestructive ? Colors.destructive : isPlain ? Colors.label : Color.accentColor)
        .contentShape(Rectangle())
    }
    .buttonStyle(RowButtonStyle(isLit: false, radius: .zero))
  }
}

#if DEBUG
  #Preview("Adding a Mac, and what can't be undone, light and dark") {
    let macs = PreviewStates.mobileSettings.macs
    LightAndDark(alignment: .top) {
      VStack(spacing: Spacing.l) {
        FormGroup(look: .sheet) {
          ActionRow(symbol: "plus", isDevice: true, title: macs.add) {}
        }
        FormGroup(look: .sheet) {
          ActionRow(title: macs.forgetMac, isDestructive: true) {}
        }
      }
      .sampleColumn(on: Colors.page)
    }
  }
#endif
