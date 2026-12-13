import SwiftUI

/// A ``FormRow`` that opens a page of its own, as a list's row on iOS does: its tile, its name and the line under it,
/// where it stands, quietly, and a chevron at its end. The whole row takes the tap, and is lit while pressed, out to
/// the group's sides. A line under the name stays on one line, as an address's does, and where the row is narrow the
/// name keeps its room and where it stands is smaller, then shortened.
struct PageLink<Page: Hashable>: View {
  /// The page it opens.
  let page: Page
  var symbol: String?
  /// The icon's look, for a section's icon of its own; nil for the group's look.
  var icon: TileLook?
  /// Whether the symbol is a device's, which keeps a round tile.
  var isDevice = false
  let title: String
  var detail: String?
  /// Where it stands, before the chevron.
  var value: String?
  /// A count, in a badge before the chevron.
  var badge: String?

  var body: some View {
    NavigationLink(value: page) {
      FormRow(symbol: symbol, icon: icon, isDevice: isDevice, title: title, detail: detail) {
        HStack(spacing: Spacing.s) {
          if let badge {
            CountBadge(count: badge)
          }
          if let value {
            Text(value)
              .font(Typography.rowValue)
              .foregroundStyle(.secondary)
              .lineLimit(1)
              .minimumScaleFactor(Typography.oneLineLeastScale)
          }
          Image(systemName: "chevron.right")
            .font(Typography.chevron)
            .foregroundStyle(.tertiary)
            .accessibilityHidden(true)
        }
        .layoutPriority(-1)
      }
      .detailInOneLine(true)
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
          ForEach(Array(PreviewStates.mobileSettings.sections.joined())) { row in
            PageLink(
              page: row.section,
              symbol: row.section.symbol,
              icon: row.section.tile,
              title: row.title,
              value: row.value,
              badge: row.badge
            )
          }
        }
        .padding(SettingsLayout.columnInset)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Palette.page)
      }
      .frame(width: SettingsLayout.column)
    }
  }
#endif
