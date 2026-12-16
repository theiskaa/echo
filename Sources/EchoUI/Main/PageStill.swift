import SwiftUI

/// The open Mac's screen on its page, in place of the Mac drawn large: a small still of its picture, which the front
/// end gives, over the Mac's icon on a tile's grey, which shows until there is a still.
struct PageStill<Still: View>: View {
  /// The SF Symbol for the Mac's kind.
  let symbol: String
  /// The still, which draws nothing while there is none.
  let still: Still

  var body: some View {
    Image(systemName: symbol)
      .font(.system(size: MainLayout.pageTileIcon))
      .foregroundStyle(.secondary)
      .frame(width: MainLayout.pageStill.width, height: MainLayout.pageStill.height)
      .background(Palette.fill, in: screen)
      .overlay {
        still
          .clipShape(screen)
      }
      .overlay {
        screen
          .strokeBorder(Palette.cardStroke, lineWidth: MainLayout.pageStillEdge)
      }
      .elevation(.still)
      .accessibilityHidden(true)
  }

  private var screen: RoundedRectangle {
    RoundedRectangle(cornerRadius: MainLayout.pageStillCorner, style: .continuous)
  }
}

#if DEBUG
  #Preview("The open Mac's still, and its icon before there is one, light and dark") {
    LightAndDark {
      HStack(spacing: Spacing.l) {
        PageStill(symbol: "macstudio", still: PreviewStates.wallpaper)
        PageStill(symbol: "macstudio", still: EmptyView())
      }
      .padding()
      .background(Palette.card)
    }
  }
#endif
