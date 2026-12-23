#if os(macOS)
  import AppKit
  import SwiftUI

  /// A window that is never shown, which draws views in turn, each the moment it takes the place of the one before:
  /// what moves there still stands where it stood, and what shows at once is in its place. No time passes, so no test
  /// that asks needs a clock.
  @MainActor
  enum UnseenWindow {
    // How often a move is looked for: a busy Mac may draw one a moment after it began.
    private static let tries = 0..<10
    // The moments a change is looked at after it came, longer in all than anything here moves, in seconds. The view is
    // told each as gone by; none is waited for.
    private static let moments = Array(repeating: 0.05, count: 12)

    /// Whether what one view changes in the other moves there, first drawn where it stood, rather than being there at
    /// once.
    ///
    /// - Parameters:
    ///   - views: The two views, the later one second.
    ///   - size: How large they are drawn.
    /// - Returns: Whether it moves.
    static func moves(_ views: [some View], size: CGSize) -> Bool {
      tries.contains { _ in
        let drawn = drawings(views, size: size)
        return drawn.count == 2 && drawn.first == drawn.last
      }
    }

    /// Whether one view takes the other's place with nothing seen to change, neither as it comes nor at any moment
    /// something there would still be moving or fading.
    ///
    /// - Parameters:
    ///   - views: The two views, the later one second.
    ///   - size: How large they are drawn.
    /// - Returns: Whether it looks the same throughout.
    static func keeps(_ views: [some View], size: CGSize) -> Bool {
      let drawn = drawings(views, size: size, moments: moments)
      // The first view come to rest, then the second as it comes and at each moment.
      let seen = drawn.suffix(moments.count + 2)
      return drawn.count == views.count * (moments.count + 1) && Set(seen).count == 1
    }

    /// The pictures of `views`, each as it takes the place of the one before, then at each of `moments` after it came.
    ///
    /// - Parameters:
    ///   - views: The views, in turn.
    ///   - size: How large they are drawn.
    ///   - moments: How long after the picture before each further one is, in seconds; none unless given.
    /// - Returns: The pictures, in the order drawn.
    static func drawings(_ views: some Sequence<some View>, size: CGSize, moments: [Double] = []) -> [Data] {
      let frame = CGRect(origin: .zero, size: size)
      let views = views.map { $0.frame(width: size.width, height: size.height, alignment: .top) }
      let hosting = NSHostingView(rootView: views.first)
      let window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: true)
      window.isReleasedWhenClosed = false
      window.contentView = hosting
      defer { window.close() }
      return views.flatMap { view in
        hosting.rootView = view
        hosting.layoutSubtreeIfNeeded()
        var pictures = [picture(of: hosting)]
        for moment in moments {
          hosting._renderForTest(interval: moment)
          pictures.append(picture(of: hosting))
        }
        return pictures.compactMap(\.self)
      }
    }

    private static func picture(of view: NSView) -> Data? {
      let picture = view.bitmapImageRepForCachingDisplay(in: view.bounds)
      if let picture {
        view.cacheDisplay(in: view.bounds, to: picture)
      }
      return picture?.tiffRepresentation
    }
  }
#endif
