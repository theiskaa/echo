import SwiftUI

/// What stands at the end of a row that leads on: where the row stands, quietly on one line. The name keeps its room
/// and the value is smaller, then shortened, where the row is narrow.
struct RowValue: View {
  /// Where the row stands.
  let value: String

  var body: some View {
    Text(value)
      .font(Typography.rowValue)
      .foregroundStyle(Colors.secondaryLabel)
      .lineLimit(1)
      .minimumScaleFactor(Typography.oneLineLeastScale)
      .layoutPriority(-1)
  }
}

#if DEBUG
  #Preview("Before a chevron, light and dark") {
    LightAndDark {
      FormGroup(look: .sheet, rowsLead: .nothing) {
        FormRow(title: "Studio") { RowValue(value: "Touch") }
          .leadingOn()
      }
      .padding()
      .frame(width: PreviewStates.phoneWidth)
      .background(Colors.page)
    }
  }
#endif
