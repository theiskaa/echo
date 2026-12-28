import SwiftUI

/// A ``FormRow`` that leaves its page for another place, as a Mac's own page: its name, its value quietly, and a
/// chevron, drawn as ``PageLink`` draws a page of its own. The whole row takes the tap, and is lit while pressed.
struct ValueWayRow: View {
  let title: String
  let value: String
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      FormRow(title: title) {
        RowValue(value: value)
      }
      .leadingOn()
      .contentShape(Rectangle())
    }
    .buttonStyle(RowButtonStyle(isLit: false, radius: .zero))
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      FormGroup(look: .sheet, rowsLead: .nothing) {
        ValueWayRow(title: "Studio", value: "Touch") {}
      }
      .padding()
      .frame(width: PreviewStates.phoneWidth)
      .background(Colors.page)
    }
  }
#endif
