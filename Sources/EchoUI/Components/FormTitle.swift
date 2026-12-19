import SwiftUI

/// The title over a ``FormGroup``, or over anything that stands in a group's place, as a card, in the look's type: a
/// heading over a window's group, a quiet label over a card's and a page's, as on Settings' pages on the Mac and iOS.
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
  #Preview("Over a group in a window, and over a page's") {
    VStack(alignment: .leading, spacing: Spacing.l) {
      FormTitle(title: PreviewStates.settingsSharing.sharingTitle, look: .window)
      FormTitle(title: PreviewStates.settingsSharing.sharingTitle, look: .page)
    }
    .padding()
  }
#endif
