import SwiftUI

/// The title over a ``FormGroup``, or over anything that stands in a group's place, as a card, in the look's type; a
/// heading where headers stand out (``SwiftUI/View/headerProminence(_:)``), as on Settings' pages on iOS.
struct FormTitle: View {
  let title: String
  let look: FormLook
  @Environment(\.headerProminence) private var prominence

  var body: some View {
    Text(title)
      .font(look.title(prominence))
      .foregroundStyle(look.titleStyle(prominence))
      .accessibilityAddTraits(.isHeader)
  }
}
