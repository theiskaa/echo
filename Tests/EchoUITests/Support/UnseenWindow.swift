#if os(macOS)
  import AppKit
  import SwiftUI

  /// A window that is never shown, which draws views in turn, each the moment it takes the place of the one before:
  /// what moves there still stands where it stood, and what shows at once is in its place. No time passes, so no test
  /// that asks needs a clock.
  @MainActor
  enum UnseenWindow {
    // How often a move is looked for: a busy Mac may draw one a moment after it began.
    private static let tries = 10

    /// Whether what one view changes in the other moves there, first drawn where it stood, rather than being there at
    /// once.
    ///
    /// - Parameters:
    ///   - views: The two views, the later one second.
    ///   - size: How large they are drawn.
    /// - Returns: Whether it moves.
    static func moves(_ views: [some View], size: CGSize) -> Bool {
      (0..<tries).contains { _ in
        let drawn = drawings(views, size: size)
        return drawn.count == 2 && drawn.first == drawn.last
      }
    }

    static func drawings(_ views: some Sequence<some View>, size: CGSize) -> [Data] {
      let frame = CGRect(origin: .zero, size: size)
      let views = views.map { $0.frame(width: size.width, height: size.height, alignment: .top) }
      let hosting = NSHostingView(rootView: views.first)
      let window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: true)
      window.isReleasedWhenClosed = false
      window.contentView = hosting
      defer { window.close() }
      return views.compactMap { view in
        hosting.rootView = view
        hosting.layoutSubtreeIfNeeded()
        let picture = hosting.bitmapImageRepForCachingDisplay(in: frame)
        if let picture {
          hosting.cacheDisplay(in: frame, to: picture)
        }
        return picture?.tiffRepresentation
      }
    }
  }
#endif
