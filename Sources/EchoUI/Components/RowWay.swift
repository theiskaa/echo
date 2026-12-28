import SwiftUI

/// The end of a row that opens something: where that stands, quietly, and a chevron. Where the row is narrow the name
/// keeps its room and the value is smaller, then shortened.
struct RowWay: View {
  /// Where it stands, before the chevron.
  var value: String?

  var body: some View {
    HStack(spacing: Spacing.s) {
      if let value {
        Text(value)
          .font(Typography.rowValue)
          .foregroundStyle(.secondary)
          .lineLimit(1)
          .minimumScaleFactor(Typography.oneLineLeastScale)
      }
      RowChevron()
    }
    .layoutPriority(-1)
  }
}

#if DEBUG
  #Preview("With a value and without one, light and dark") {
    LightAndDark {
      FormGroup(look: .sheet, rowsLead: .nothing) {
        FormRow(title: "Studio") { RowWay(value: "Touch") }
        FormRow(title: PreviewStates.macLinks.rename) { RowWay() }
      }
      .padding()
      .frame(width: PreviewStates.phoneWidth)
      .background(Colors.page)
    }
  }
#endif
