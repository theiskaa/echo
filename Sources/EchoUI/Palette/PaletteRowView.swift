import SwiftUI

/// A row of the command palette: its symbol in the column the field's glyph stands in, its name with the matched
/// letters bold, beside it what tells it from another of its name, as a window's app, and at the trailing end its keys
/// in the tertiary colour, or why it can't run where its section doesn't say so once; under the name where the row is
/// too narrow for both, as at the largest text sizes. Lit, it stands on a tint of the accent, its symbol in the accent;
/// pressed by a finger, on the pressed fill at once, as a system list's row (``PaletteRowPressStyle``); a row that
/// can't run steps back and takes no tap. VoiceOver reads its name, what tells it from another, its keys, then why it
/// can't run.
struct PaletteRowView: View {
  let row: PaletteRow
  /// Whether it is lit, so Return runs it.
  let lit: Bool
  /// Whether it says why it can't run itself, where its section doesn't.
  let saysWhy: Bool
  /// The highlight's corners, concentric with the panel's.
  let radius: CGFloat
  let run: () -> Void
  @ScaledMetric(relativeTo: .body) private var least = PaletteLayout.row

  var body: some View {
    Button(action: run) {
      HStack(spacing: PaletteLayout.rowGap) {
        PaletteSymbol(name: row.symbol, icon: row.icon, style: symbolStyle)
          .dynamicTypeSize(...PaletteLayout.largestSymbolType)
        ViewThatFits(in: .horizontal) {
          HStack(spacing: PaletteLayout.rowGap) {
            name
              .lineLimit(1)
            detail
              .lineLimit(1)
            Spacer(minLength: .zero)
            trailing
          }
          VStack(alignment: .leading, spacing: Spacing.xxs) {
            name
              .lineLimit(nameLines)
            HStack(spacing: PaletteLayout.rowGap) {
              detail
              trailing
            }
          }
          .frame(maxWidth: .infinity, alignment: .leading)
        }
      }
      .padding(.horizontal, PaletteLayout.rowInset)
      .padding(.vertical, PaletteLayout.rowPadding)
      .frame(maxWidth: .infinity, minHeight: least, alignment: .leading)
      .background {
        if lit {
          RoundedRectangle(cornerRadius: radius, style: .continuous)
            .fill(Colors.paletteTint)
        }
      }
      .contentShape(Rectangle())
    }
    #if os(iOS)
      .buttonStyle(PaletteRowPressStyle(radius: radius))
    #else
      .buttonStyle(.plain)
    #endif
    .disabled(!row.runs)
    .accessibilityLabel(row.title)
    .accessibilityValue(row.value)
    .accessibilityHint(row.reason ?? "")
    .accessibilityAddTraits(lit ? [.isButton, .isSelected] : .isButton)
  }

  private var name: some View {
    PaletteRowTitle(title: row.title, matched: row.matched)
      .font(Typography.body)
      .foregroundStyle(row.runs ? Colors.label : Colors.secondaryLabel)
      .fixedSize(horizontal: false, vertical: true)
  }

  // Echo's own names are short, and wrap whole at the largest text sizes; a window's title may go on for ever.
  private var nameLines: Int? {
    row.detail == nil ? nil : 2
  }

  @ViewBuilder private var detail: some View {
    if let detail = row.detail {
      Text(detail)
        .font(Typography.small)
        .foregroundStyle(Colors.secondaryLabel)
    }
  }

  @ViewBuilder private var trailing: some View {
    if saysWhy, let reason = row.reason {
      Text(reason)
        .font(Typography.caption)
        .foregroundStyle(Colors.secondaryLabel)
        .fixedSize(horizontal: false, vertical: true)
    } else if let keys = row.keys {
      Text(keys)
        .font(Typography.small)
        .monospacedDigit()
        .foregroundStyle(Colors.secondaryLabel)
    }
  }

  private var symbolStyle: Color {
    if lit {
      return .accentColor
    }
    return row.runs ? Colors.secondaryLabel : Colors.tertiaryLabel
  }
}

/// Drawn again only as what it shows changes, not as the palette round it does, which it does several times as it
/// opens.
extension PaletteRowView: Equatable {
  nonisolated static func == (one: PaletteRowView, other: PaletteRowView) -> Bool {
    one.row == other.row && one.lit == other.lit && one.saysWhy == other.saysWhy && one.radius == other.radius
  }
}

#if DEBUG
  #Preview("Runs, lit, greyed under its reason, and what a Mac names") {
    LightAndDark {
      VStack(spacing: .zero) {
        ForEach(PreviewStates.paletteWatching.rows.prefix(4)) { row in
          PaletteRowView(row: row, lit: false, saysWhy: true, radius: PaletteLayout.radius) {}
        }
        PaletteRowView(row: PreviewStates.palette.rows[1], lit: true, saysWhy: true, radius: PaletteLayout.radius) {}
        ForEach(PreviewStates.paletteMac.rows) { row in
          PaletteRowView(row: row, lit: false, saysWhy: true, radius: PaletteLayout.radius) {}
        }
      }
      .padding()
    }
  }
#endif
