import SwiftUI

/// The home's bar where a clock shares its row, as on a folded iPhone Duo: the lockup and the home's buttons in one
/// item of the bar, which ends where the clock begins whether that shows or not. As items of their own the system laid
/// them out with the clock hidden as the page over the home slid away, and moved them once it had.
struct HomeBarRow<Lockup: View>: View {
  /// The clock's room in the row (``PageTurn/clockRoom(for:)``).
  let clock: PageTurn.ClockRoom
  /// What the scan button does; nil where the bar has none.
  let add: HomeAction?
  /// "Settings", the gear's name.
  let settings: String
  let send: (MobileEvent) -> Void
  @ViewBuilder let lockup: Lockup
  // The row's width up to the clock, and where that began as it was measured.
  @State private var measured: (width: CGFloat, clock: CGFloat)?

  var body: some View {
    HStack(spacing: HomeLayout.barGap) {
      lockup
      // They come with the clock where nobody knows yet where it begins, as it would come over them. Their room is
      // kept, or the row would grow taller with them and the bar move it.
      if clock.begins == nil {
        buttons
          .hidden()
      } else {
        buttons
      }
    }
    // Measured once and kept: the bar takes the clock's room, or gets it, a moment before the row hears of it, and a
    // row that only kept that room free moved the gear there and back.
    .frame(width: measured?.clock == clock.begins ? measured?.width : nil)
    // Asks for more than the bar has, so the bar gives it all its room.
    .frame(idealWidth: clock.bar, maxWidth: .infinity, alignment: .leading)
    .onGeometryChange(for: PageTurn.ClockRoom.Given.self) { [clock] proxy in
      PageTurn.ClockRoom.Given(width: proxy.size.width, clock: clock)
    } action: { given in
      if let width = given.row, let begins = given.clock.begins {
        measured = (width, begins)
      }
    }
  }

  private var buttons: some View {
    HomeBarButtons(
      add: add,
      settings: settings,
      side: add == nil ? HomeLayout.barButtonBesideClock : HomeLayout.barButton,
      send: send
    )
  }
}

#if DEBUG
  #Preview("Beside a clock that is hidden") {
    LightAndDark {
      HomeBarRow(
        clock: PageTurn.ClockRoom(bar: HomeLayout.listColumn, begins: HomeLayout.listColumn / 2, free: .zero),
        add: nil,
        settings: PreviewStates.homeOpen.settings
      ) { _ in
      } lockup: {
        HomeLockup(name: PreviewStates.homeOpen.title)
          .frame(maxWidth: .infinity, alignment: .leading)
      }
      .frame(width: HomeLayout.listColumn)
    }
  }

  #Preview("With the scan button, in a low room") {
    LightAndDark {
      HomeBarRow(
        clock: PageTurn.ClockRoom(bar: HomeLayout.listColumn, begins: HomeLayout.listColumn / 2, free: .zero),
        add: PreviewStates.homeOpen.add,
        settings: PreviewStates.homeOpen.settings
      ) { _ in
      } lockup: {
        HomeLockup(name: PreviewStates.homeOpen.title)
          .frame(maxWidth: .infinity, alignment: .leading)
      }
      .frame(width: HomeLayout.listColumn)
    }
  }
#endif
