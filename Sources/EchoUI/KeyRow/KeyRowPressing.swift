import SwiftUI

/// A key of the keys row pressed as a finger touches it, by way of the device's watch of every finger
/// (``KeyRowPressFeed``): the key says where it stands while it shows and hears what a finger on it did, its points
/// turned into the row's room. Where the device brings no feed the key hears nothing.
struct KeyRowPressing: ViewModifier {
  let feed: KeyRowPressFeed?
  let tell: (KeyRowPressChange) -> Void
  // The key, to the feed, while it shows.
  @State private var id = UUID()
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
        .onDisappear { feed.hide(id) }
    } else {
      content
    }
  }

  // The key where it stands now, its changes' points turned from the window's into the row's.
  private func show(on feed: KeyRowPressFeed) {
    let dx = inRow.minX - inWindow.minX
    let dy = inRow.minY - inWindow.minY
    let row = { (point: CGPoint) in CGPoint(x: point.x + dx, y: point.y + dy) }
    feed.show(id, at: inWindow) { change in
      switch change {
      case .landed(let point): tell(.landed(row(point)))
      case .moved(let point, let translation): tell(.moved(row(point), translation))
      case .lifted: tell(.lifted)
      case .taken: tell(.taken)
      }
    }
  }
}
