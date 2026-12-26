import SwiftUI

/// A key of the keys row pressed as a finger touches it, by way of the device's watch of every finger
/// (``KeyRowPressFeed``); with no feed, as on a Mac, it hears nothing. The row's two pages of keys stand in one place
/// and the feed finds keys by where they stand, so a key is in it only while its page shows and it is enabled, and not
/// while the keys settle in Take Control's place (``KeysSettle``).
struct KeyRowPressing: ViewModifier {
  let feed: KeyRowPressFeed?
  // The key it presses: a cell that changes key in place tells the feed again, so its changes reach the new key.
  let cap: KeyRowCap
  /// How far past the key a finger may slide before it takes its press back; nil where it never does.
  let slack: CGFloat?
  let tell: (KeyRowPressChange) -> Void
  @Environment(\.keysHome) private var home
  @Environment(\.keyReach) private var reach
  @Environment(\.keysPageHidden) private var pageHidden
  @Environment(\.keysSettle) private var settles
  @Environment(\.isEnabled) private var isEnabled
  @State private var id = UUID()
  @State private var place: KeyRowKeyPlace?

  func body(content: Content) -> some View {
    if let feed {
      content
        .onGeometryChange(for: KeyRowKeyPlace.self, of: KeyRowKeyPlace.init) { place in
          self.place = place
          update(on: feed)
        }
        .onChange(of: touchable) {
          update(on: feed)
        }
        .onChange(of: cap) {
          update(on: feed)
        }
        .onChange(of: slack) {
          update(on: feed)
        }
        .onChange(of: reach) {
          update(on: feed)
        }
        .onDisappear { feed.hide(id) }
    } else {
      content
    }
  }

  private var touchable: Bool {
    !pageHidden && !settles && isEnabled
  }

  private func update(on feed: KeyRowPressFeed) {
    guard touchable, let place else {
      feed.hide(id)
      return
    }
    feed.show(id, in: home, at: reach.room(place.inWindow), slack: slack) { change in
      switch change {
      case .landed(let point): tell(.landed(place.row(point)))
      case .moved(let point, let translation): tell(.moved(place.row(point), translation))
      case .lifted, .taken: tell(change)
      }
    }
  }
}
