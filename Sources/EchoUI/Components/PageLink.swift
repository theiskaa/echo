import SwiftUI

/// A ``FormRow`` that opens a page of its own, as a list's row on iOS does: its tile, its name, where it stands,
/// quietly, and a chevron at its end. The whole row takes the tap, and is lit while pressed, out to the group's sides.
/// Where the row is narrow the name keeps its room and where it stands is smaller, then shortened.
struct PageLink<Page: Hashable>: View {
  /// The page it opens.
  let page: Page
  var symbol: String?
  /// The icon's look, for a section's icon of its own; nil for the group's look.
  var icon: TileLook?
  let title: String
  /// Where it stands, before the chevron.
  var value: String?

  var body: some View {
    NavigationLink(value: page) {
      FormRow(symbol: symbol, icon: icon, title: title) {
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
      .contentShape(Rectangle())
    }
    .buttonStyle(RowButtonStyle(isLit: false, radius: .zero))
  }
}

#if DEBUG
  #Preview("A section's rows, light and dark") {
    LightAndDark(alignment: .top) {
      NavigationStack {
        FormGroup(look: .sheet, rowsLead: .icon) {
          ForEach(PreviewStates.mobileSettings.sections) { row in
            PageLink(
              page: row.section,
              symbol: row.section.symbol,
              icon: row.section.tile,
              title: row.title,
              value: row.value
            )
          }
        }
        .padding(SettingsLayout.columnInset)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Colors.page)
      }
      .frame(width: SettingsLayout.column)
    }
  }
#endif
