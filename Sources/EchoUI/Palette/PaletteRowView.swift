import SwiftUI

/// A row of the command palette, as All Keys draws its rows: the symbol in a column of its own, the name, and the keys
/// that do it too at the trailing end, smaller and in the secondary colour, going under the name at the largest text
/// sizes. Selected, it stands on the accent, its words in white and its keys a step back; a row that can't run now is
/// dimmed, the reason under its name, and takes no tap. VoiceOver reads its name, then dimmed, then the reason.
struct PaletteRowView: View {
  let row: PaletteRow
  /// Whether it is selected, so Return runs it.
  let selected: Bool
  let run: () -> Void
  @Environment(\.dynamicTypeSize) private var typeSize

  var body: some View {
    // A row that runs is a button; a dimmed one draws the same, takes no tap, and reads as dimmed, its colours its
    // own rather than a disabled button's fade over them.
    Group {
      if row.runs {
        Button(action: run) {
          label
        }
        .buttonStyle(.plain)
      } else {
        label
      }
    }
    .disabled(!row.runs)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(row.title)
    .accessibilityHint(row.reason ?? "")
    .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
  }

  private var label: some View {
    HStack(spacing: PaletteLayout.rowGap) {
      PaletteSymbol(name: row.symbol, style: symbolStyle)
      words
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .contentShape(Rectangle())
  }

  // The name, the reason under it, and the keys: beside them, or under them at the largest text sizes.
  private var words: some View {
    let stacked = typeSize.isAccessibilitySize
    let layout = stacked ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
    return layout {
      VStack(alignment: .leading, spacing: PaletteLayout.reasonGap) {
        Text(row.title)
          .font(Typography.body)
          .foregroundStyle(titleStyle)
        if let reason = row.reason {
          Text(reason)
            .font(Typography.caption)
            .foregroundStyle(Palette.secondaryLabel)
        }
      }
      .fixedSize(horizontal: false, vertical: true)
      if !stacked {
        Spacer(minLength: Spacing.s)
      }
      if let keys = row.keys {
        Text(keys)
          .font(Typography.small)
          .monospacedDigit()
          .foregroundStyle(keysStyle)
      }
    }
  }

  private var titleStyle: Color {
    if selected {
      return .white
    }
    return row.runs ? Palette.label : Palette.secondaryLabel
  }

  private var keysStyle: Color {
    selected ? Palette.paletteKeysOnAccent : Palette.secondaryLabel
  }

  private var symbolStyle: Color {
    if selected {
      return .white
    }
    return row.runs ? Palette.label : Palette.tertiaryLabel
  }
}

#if DEBUG
  #Preview("Runs, selected, and dimmed under its reason") {
    LightAndDark {
      VStack(spacing: .zero) {
        ForEach(PreviewStates.paletteWatching.rows.prefix(4)) { row in
          PaletteRowView(row: row, selected: false) {}
        }
        PaletteRowView(row: PreviewStates.palette.rows[1], selected: true) {}
          .background(
            Color.accentColor,
            in: RoundedRectangle(cornerRadius: PaletteLayout.highlightRadius, style: .continuous)
          )
      }
      .padding()
    }
  }
#endif
