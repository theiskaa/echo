import SwiftUI

/// ⌘ in a middle of the keys row that scrolls, met by the device's slide (``KeyRowSlideFeed``): while it shows, it
/// says where it stands in the window, and tells the middle what the finger did, its points in the row's room.
struct KeyRowSlides: ViewModifier {
  /// Where the device's slide meets the key; nil for none.
  let feed: KeyRowSlideFeed?
  /// Where the key's changes go, their points in the row's room.
  let tell: (KeyRowSlideChange) -> Void
  // Where the key stands, in the window and in the row's room.
  @State private var inWindow = CGRect.zero
  @State private var inRow = CGRect.zero

  func body(content: Content) -> some View {
    if let feed {
      content
        .onGeometryChange(for: CGRect.self) { proxy in
          proxy.frame(in: .global)
        } action: { frame in
          inWindow = frame
          show(on: feed)
        }
        .onGeometryChange(for: CGRect.self) { proxy in
          proxy.frame(in: KeyRowLayout.rowSpace)
        } action: { frame in
          inRow = frame
          show(on: feed)
        }
        .onDisappear { feed.hide() }
    } else {
      content
    }
  }

  // The key where it stands now, its changes' points turned from the window's into the row's.
  private func show(on feed: KeyRowSlideFeed) {
    let dx = inRow.minX - inWindow.minX
    let dy = inRow.minY - inWindow.minY
    let row = { (point: CGPoint) in CGPoint(x: point.x + dx, y: point.y + dy) }
    feed.show(at: inWindow) { change in
      switch change {
      case .held(let landing, let now): tell(.held(landing: row(landing), now: row(now)))
      case .moved(let point): tell(.moved(row(point)))
      case .lifted(let point): tell(.lifted(row(point)))
      case .taken: tell(.taken)
      }
    }
  }
}
