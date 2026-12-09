import SwiftUI

/// A page that scrolls when it is taller than its room, as one is when the person's text size is large or the room is
/// small, clear of the room's sides. The page is given no less than the room's height, so one that fits stands where
/// its alignment puts it, in the middle or from the top, and it bounces only when there is more of it to scroll to.
/// When the keyboard comes up for a row's field, the page scrolls as little as brings the whole row clear of it, or
/// the part of the page that goes with the field (``ClearOfKeyboard``).
/// The Mac's window wraps no page in it, since text there keeps its size and the window has a least height.
struct PageScroll<Page: View>: View {
  /// Where a page shorter than its room stands in it.
  var alignment = Alignment.center
  @ViewBuilder let page: Page
  @State private var focused: UUID?

  var body: some View {
    GeometryReader { room in
      ScrollViewReader { scroller in
        ScrollView {
          page
            .padding(.horizontal, Spacing.xl)
            .frame(maxWidth: .infinity, minHeight: room.size.height, alignment: alignment)
        }
        .scrollBounceBehavior(.basedOnSize)
        .onPreferenceChange(FocusedRowField.self) { focused = $0 }
        // The room shrinks as the keyboard comes up, and the field it came up for may move between rows.
        .onChange(of: room.size.height) { reveal(with: scroller) }
        .onChange(of: focused) { reveal(with: scroller) }
      }
    }
  }

  private func reveal(with scroller: ScrollViewProxy) {
    guard let focused else {
      return
    }
    withAnimation {
      scroller.scrollTo(focused)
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
