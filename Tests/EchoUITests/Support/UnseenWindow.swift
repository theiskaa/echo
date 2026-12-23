#if os(macOS)
  import AppKit
  import SwiftUI

  /// A window that is never shown, which draws views in turn, each the moment it takes the place of the one before:
  /// what moves there still stands where it stood, and what shows at once is in its place. No time passes, so no test
  /// that asks needs a clock.
  @MainActor
  enum UnseenWindow {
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
