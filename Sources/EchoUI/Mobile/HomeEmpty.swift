import SwiftUI

/// The home on iOS while this device knows no Mac: the app's icon, that there are none yet, what adding one
/// gives, and Add a Mac where the page for adding one isn't beside it.
struct HomeEmpty: View {
  let empty: HomeEmptyState
  /// Shows the page for adding a Mac; nil where it already shows beside the home, which then has no button.
  let add: (() -> Void)?

  var body: some View {
    PageIntro(title: empty.title, detail: empty.detail, icon: HomeLayout.emptyIcon) {
      if let add {
        Button(empty.add, action: add)
      }
    }
  }
}

#if DEBUG
  #Preview("With its button and without, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.xxxl) {
        HomeEmpty(empty: PreviewStates.homeEmpty) {}
        HomeEmpty(empty: PreviewStates.homeEmpty, add: nil)
      }
      .padding()
      .frame(width: PreviewStates.phoneWidth)
      .background(Palette.listGround)
    }
  }
#endif
