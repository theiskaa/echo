import SwiftUI

/// A visit's bar where a clock shares its row, as on a folded iPhone Duo: the bar's words and buttons in one item, as
/// wide as the row is without the clock, from the first picture of the page that slides in. As items of their own the
/// system laid them out for the clock's room, as that was still going, and moved them once the page had slid.
struct VisitBarRow<Content: View>: View {
  /// The bar's room, without the clock once that is asked to go (``PageTurn/pageRoom(for:)``).
  let room: BarRoom
  @ViewBuilder let content: Content
  // Where the row starts across the window at rest; nil until it is measured.
  @State private var leading: CGFloat?

  var body: some View {
    HStack(spacing: HomeLayout.barGap) {
      content
    }
    .frame(width: leading.map { max(.zero, room.clear - $0) }, alignment: .trailing)
    // Stands past the end of an item the bar still keeps clear of the clock, and asks for more than the bar has, so the
    // bar gives it all its room.
    .frame(minWidth: .zero, idealWidth: room.width, maxWidth: .infinity, alignment: .leading)
    .onGeometryChange(for: CGFloat.self) { proxy in
      proxy.frame(in: .global).minX
    } action: { start in
      // The least of them: a page sliding in or away has the row further on, and takes it along as wide as it is.
      leading = min(leading ?? start, start)
    }
    // Measured afresh in a window of another width, as its row may start further on.
    .id(room.width)
  }
}

#if DEBUG
  #Preview("Beside a clock that is hidden") {
    LightAndDark {
      VisitBarRow(room: BarRoom(width: HomeLayout.listColumn, reserved: [])) {
        Text(PreviewStates.homeOpen.title)
          .frame(maxWidth: .infinity, alignment: .leading)
        Button(PreviewStates.homeOpen.settings) {}
          .buttonStyle(.glass)
      }
      .frame(width: HomeLayout.listColumn)
    }
  }
#endif
