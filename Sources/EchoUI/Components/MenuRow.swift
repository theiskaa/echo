import SwiftUI

/// A ``FormRow``, with its tile where it has a symbol and the line under its title where it has one, that ends in the
/// system's menu of choices, the chosen one showing, at its own width: in the accent with the up and down chevrons
/// after it, as iOS draws it, on the Mac too (``ControlLayout/menuDrawsChoice``). Where the menu may go under the row's
/// name (``ControlLayout/controlMayGoUnder(at:)``), the chosen one stands on one line, smaller where the row is
/// narrower than it: the system's own menu breaks a long choice inside a word there.
struct MenuRow: View {
  let row: MenuRowState
  let choose: (Int) -> Void
  @Environment(\.dynamicTypeSize) private var textSize

  var body: some View {
    FormRow(symbol: row.symbol, title: row.title, detail: row.detail) {
      if ControlLayout.menuDrawsChoice {
        Menu {
          choices
        } label: {
          chosen
            .foregroundStyle(Color.accentColor)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .accessibilityLabel(row.title)
        .accessibilityValue(row.chosenTitle)
      } else if ControlLayout.controlMayGoUnder(at: textSize) {
        Menu {
          choices
        } label: {
          chosen
        }
        .accessibilityLabel(row.title)
        .accessibilityValue(row.chosenTitle)
      } else {
        choices
          .pickerStyle(.menu)
          .labelsHidden()
          .fixedSize()
      }
    }
  }

  // The chosen one, with the up and down chevrons after it.
  private var chosen: some View {
    HStack(spacing: Spacing.xs) {
      Text(row.chosenTitle)
        .lineLimit(1)
        .minimumScaleFactor(Typography.oneLineLeastScale)
      Image(systemName: "chevron.up.chevron.down")
        .font(Typography.chevron)
    }
    .font(Typography.rowValue)
  }

  private var choices: some View {
    Picker(row.title, selection: Binding(get: { row.chosen }, set: { choose($0) })) {
      ForEach(row.choices.indices, id: \.self) { index in
        Text(row.choices[index])
          .tag(index)
      }
    }
  }
}

#if DEBUG
  #Preview("Show Keys, light and dark") {
    LightAndDark(alignment: .top) {
      FormGroup(look: .sheet) {
        MenuRow(row: PreviewStates.mobileSettings.keyboard.showKeys) { _ in }
      }
      .padding(SettingsLayout.columnInset)
      .frame(width: SettingsLayout.column)
      .background(Palette.page)
    }
  }
#endif
