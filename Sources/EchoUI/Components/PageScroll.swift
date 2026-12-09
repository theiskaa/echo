import SwiftUI

/// A page that scrolls when it is taller than its room, as one is when the person's text size is large or the room is
/// small. The page is given no less than the room's height, so one that fits stands where its own view puts it, and
/// it bounces only when there is more of it to scroll to. The Mac's window wraps no page in it, since text there keeps
/// its size and the window has a least height.
struct PageScroll<Page: View>: View {
  @ViewBuilder let page: Page

  var body: some View {
    GeometryReader { room in
      ScrollView {
        page
          .frame(maxWidth: .infinity, minHeight: room.size.height)
      }
      .scrollBounceBehavior(.basedOnSize)
    }
  }
}

#if DEBUG
  #Preview("A page that fits, and one taller than its room") {
    HStack(spacing: 0) {
      PageScroll {
        MacPage(page: PreviewStates.macPages[0]) { _ in }
      }
      .frame(width: 480, height: 480)
      .background(Palette.page)
      Divider()
      PageScroll {
        MacPage(page: PreviewStates.macPages[0]) { _ in }
      }
      .frame(width: 480, height: 240)
      .background(Palette.page)
    }
  }

  #Preview("A message taller than its room, dark") {
    PageScroll {
      ViewerMessageView(message: PreviewStates.lostPairing, ground: Palette.page) { _ in }
    }
    .frame(width: 320, height: 200)
    .preferredColorScheme(.dark)
  }
#endif
