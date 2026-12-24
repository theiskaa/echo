import SwiftUI

/// ⌘ in a middle of the keys row that scrolls, met by the device's slide (``KeyRowSlideFeed``): while it shows, it
/// says where it stands in the window, and tells the middle what the finger did, its points in the row's room.
struct KeyRowSlides: ViewModifier {
  /// Where the device's slide meets the key; nil for none.
  let feed: KeyRowSlideFeed?
  /// Where the key's changes go, their points in the row's room.
  let tell: (KeyRowSlideChange) -> Void
  @Environment(\.keysHome) private var home
  @State private var id = UUID()

  func body(content: Content) -> some View {
    if let feed {
      content
        .onGeometryChange(for: KeyRowKeyPlace.self, of: KeyRowKeyPlace.init) { place in
          show(place, on: feed)
        }
        .onDisappear { feed.hide(id) }
    } else {
      content
    }
  }

  private func show(_ place: KeyRowKeyPlace, on feed: KeyRowSlideFeed) {
    feed.show(id, in: home, at: place.inWindow) { change in
      switch change {
      case .held(let landing, let now): tell(.held(landing: place.row(landing), now: place.row(now)))
      case .moved(let point): tell(.moved(place.row(point)))
      case .lifted(let point): tell(.lifted(place.row(point)))
      case .taken: tell(.taken)
      }
    }
  }
}
