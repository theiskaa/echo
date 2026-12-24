import SwiftUI

/// The title over a ``FormGroup``, or over anything that stands in a group's place, as a card, in the look's type: a
/// label in the Mac's Settings, a quiet one on a page, as on Settings' pages on iOS.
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

#if DEBUG
  #Preview("In the Mac's Settings, and over a page's group") {
    VStack(alignment: .leading, spacing: Spacing.l) {
      FormTitle(title: PreviewStates.settingsSharing.sharingTitle, look: .card)
      FormTitle(title: PreviewStates.settingsSharing.sharingTitle, look: .page)
    }
    .padding()
  }
#endif
