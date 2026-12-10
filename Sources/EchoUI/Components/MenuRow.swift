import SwiftUI

/// A ``FormRow`` that ends in the system's menu of choices, the chosen one showing.
struct MenuRow: View {
  let row: MenuRowState
  let choose: (Int) -> Void

  var body: some View {
    FormRow(title: row.title) {
      Picker(row.title, selection: Binding(get: { row.chosen }, set: { choose($0) })) {
        ForEach(row.choices.indices, id: \.self) { index in
          Text(row.choices[index])
            .tag(index)
        }
      }
      .pickerStyle(.menu)
      .labelsHidden()
      .fixedSize()
    }
  }
}
