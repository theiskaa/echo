import SwiftUI

/// The title over a ``FormGroup``, or over anything that stands in a group's place, as a card, in the look's type: a
/// label on the Mac, a quiet one on iOS's pages.
struct FormTitle: View {
  let title: String
  let look: FormLook

  var body: some View {
    Text(title)
      .font(look.title)
      .foregroundStyle(look.titleStyle)
      .fixedSize(horizontal: false, vertical: true)
      .accessibilityAddTraits(.isHeader)
  }
}

#if DEBUG
  #Preview("On the main window's card, and in the Mac's Settings") {
    VStack(alignment: .leading, spacing: Spacing.l) {
      FormTitle(title: PreviewStates.nearbyMacs.heading, look: .card)
      FormTitle(title: PreviewStates.settingsPermissions.title, look: .settings)
    }
    .padding()
  }
#endif
