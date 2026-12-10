import SwiftUI

/// The title over a ``FormGroup``, or over anything that stands in a group's place, as a card, in the look's type.
struct FormTitle: View {
  let title: String
  let look: FormLook

  var body: some View {
    Text(title)
      .font(look.title)
      .foregroundStyle(look.titleStyle)
      .accessibilityAddTraits(.isHeader)
  }
}
