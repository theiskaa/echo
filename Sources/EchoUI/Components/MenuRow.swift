import SwiftUI

/// A ``FormRow``, with its tile where it has a symbol and the line under its title where it has one, that ends in the
/// system's menu of choices, the chosen one showing, at its own width: before chevrons on a circle on the Mac. Where
/// the menu may go under the row's name (``ControlLayout/controlMayGoUnder(at:wide:)``), as wherever text grows, the
/// chosen one stands on one line, quietly, as a row's value, smaller where the row is narrower than it: the system's
/// own menu keeps its room beside the name and breaks the name, or a long choice, inside a word there. VoiceOver comes
/// to the menu alone, named by the row's words.
struct MenuRow: View {
  let row: MenuRowState
  let choose: (Int) -> Void
  @Environment(\.formLook) private var look
  @Environment(\.dynamicTypeSize) private var textSize

  var body: some View {
    FormRow(symbol: row.symbol, tint: row.tint, title: row.title, detail: row.detail) {
      if ControlLayout.growsWithText {
        Menu {
          choices
        } label: {
          HStack(spacing: Spacing.xs) {
            Text(row.chosenTitle)
              .lineLimit(textSize.isAccessibilitySize ? nil : 1)
              .minimumScaleFactor(textSize.isAccessibilitySize ? 1 : Typography.oneLineLeastScale)
              .multilineTextAlignment(.leading)
            Image(systemName: "chevron.up.chevron.down")
              .font(Typography.chevron)
          }
          .font(Typography.rowValue)
          // The colour itself, as a menu's label draws the secondary style in its tint. The choice reads as a value,
          // as the values of the rows beside it do: a page's accent is what is chosen and what is on.
          .foregroundStyle(Colors.secondaryLabel)
          // Its words on more lines than one keep the row's own room over and under them.
          .padding(.vertical, look.rowInset.top)
          .frame(minHeight: look.rowHeight)
          .contentShape(Rectangle())
        }
        // The choice takes a touch as tall as its row, and none of the row's height.
        .padding(.vertical, -look.rowInset.top)
        .rowSpoken(row.title, detail: row.detail)
        .accessibilityValue(row.chosenTitle)
      } else {
        Menu {
          choices
            .pickerStyle(.inline)
            .labelsHidden()
        } label: {
          HStack(spacing: Spacing.s) {
            Text(row.chosenTitle)
              .font(look.name)
            Image(systemName: "chevron.up.chevron.down")
              .font(Typography.choiceChevron)
              .frame(width: SettingsLayout.choiceCircle, height: SettingsLayout.choiceCircle)
              .background(Colors.fill, in: Circle())
          }
          .contentShape(Rectangle())
        }
        .menuStyle(.button)
        .menuIndicator(.hidden)
        .buttonStyle(.plain)
        .fixedSize()
        .rowSpoken(row.title, detail: row.detail)
        .accessibilityValue(row.chosenTitle)
      }
    }
    .endingWide()
    .spokenByControl()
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
      .sampleColumn(on: Colors.page)
    }
  }
#endif
