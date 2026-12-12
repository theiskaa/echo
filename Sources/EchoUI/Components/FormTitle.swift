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

#if DEBUG
  #Preview("Over a group in a window, and as a page's heading") {
    VStack(alignment: .leading, spacing: Spacing.l) {
      FormTitle(title: PreviewStates.settingsSharing.sharingTitle, look: .window)
      FormTitle(title: PreviewStates.settingsSharing.sharingTitle, look: .page)
        .headerProminence(.increased)
    }
    .padding()
  }
#endif
