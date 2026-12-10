import SwiftUI

/// A ``FormRow`` that ends in the system's menu of choices, the chosen one showing, at its own width. Where the menu
/// may go under the row's name (``ControlLayout/controlMayGoUnder(at:)``), the chosen one stands on one line, smaller
/// where the row is narrower than it: the system's own menu breaks a long choice inside a word there.
struct MenuRow: View {
  let row: MenuRowState
  let choose: (Int) -> Void
  @Environment(\.dynamicTypeSize) private var textSize

  var body: some View {
    FormRow(title: row.title) {
      if ControlLayout.controlMayGoUnder(at: textSize) {
        Menu {
          choices
        } label: {
          HStack(spacing: Spacing.xs) {
            Text(row.chosenTitle)
              .lineLimit(1)
              .minimumScaleFactor(Typography.oneLineLeastScale)
            Image(systemName: "chevron.up.chevron.down")
              .font(Typography.chevron)
          }
          .font(Typography.rowValue)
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
    HStack(alignment: .top, spacing: 0) {
      ForEach([ColorScheme.light, .dark], id: \.self) { scheme in
        FormGroup(look: .sheet) {
          MenuRow(row: PreviewStates.mobileSettings.keyboard.showKeys) { _ in }
        }
        .padding(SettingsLayout.columnInset)
        .frame(width: SettingsLayout.column)
        .background(Palette.page)
        .environment(\.colorScheme, scheme)
      }
    }
  }
#endif
