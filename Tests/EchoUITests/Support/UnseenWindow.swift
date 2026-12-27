#if os(macOS)
  import AppKit
  import SwiftUI

  /// A window that is never shown, where views take each other's place, each looked at the moment it comes: what moves
  /// there still stands where it stood, and what shows at once is in its place. No time passes, so no test that asks
  /// needs a clock.
  @MainActor
  enum UnseenWindow {
    // How often a move is looked for: a busy Mac may draw one a moment after it began.
    private static let tries = 0..<10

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

    /// Whether the row that holds a control stays the same row as one view takes the other's place: its field, with the
    /// letters and the caret in it, or its spinner is the very one that was there. A row made anew makes another,
    /// whether it fades in or is there at once.
    ///
    /// - Parameters:
    ///   - control: The kind of AppKit view the row holds.
    ///   - views: The two views, the later one second.
    ///   - size: How large they are laid out.
    /// - Returns: Whether the later view shows the first one's controls of that kind, and no others.
    static func keeps<Control: NSView>(_ control: Control.Type, in views: [some View], size: CGSize) -> Bool {
      let shown = show(views, size: size) { controls(control, in: $0) }
      guard shown.count == 2, let first = shown.first, let last = shown.last else {
        return false
      }
      return !first.isEmpty && first.elementsEqual(last, by: ===)
    }

    /// The pictures of `views`, each as it takes the place of the one before.
    ///
    /// - Parameters:
    ///   - views: The views, in turn.
    ///   - size: How large they are drawn.
    /// - Returns: The pictures, in the order drawn.
    static func drawings(_ views: some Sequence<some View>, size: CGSize) -> [Data] {
      show(views, size: size) { hosting in
        let picture = hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds)
        if let picture {
          hosting.cacheDisplay(in: hosting.bounds, to: picture)
        }
        return picture?.tiffRepresentation
      }
      .compactMap(\.self)
    }

    /// What VoiceOver comes to in a view, each thing by what it says, or empty where it says nothing. SwiftUI tells it
    /// only while the app says something like VoiceOver is there, which it does for as long as this looks.
    ///
    /// - Parameters:
    ///   - view: The view.
    ///   - size: How large it is laid out.
    /// - Returns: What each thing says, in the order VoiceOver comes to them.
    static func spoken(in view: some View, size: CGSize) -> [String] {
      let app = NSApplication.shared
      app.setValue(true, forKey: listening)
      defer { app.setValue(false, forKey: listening) }
      return show([view], size: size) { words(in: $0) }
        .flatMap(\.self)
    }

    private static let listening = "accessibilityEnhancedUserInterface"

    // What each thing in `parent` says, its name, an AppKit control's title, its value and its hint, and what is in it.
    // What only holds others is left out, and a scroll bar whole.
    private static func words(in parent: NSObject) -> [String] {
      let children = parent.value(forKey: "accessibilityChildren") as? [NSObject] ?? []
      return children.flatMap { child -> [String] in
        switch child.value(forKey: "accessibilityRole") as? String {
        case NSAccessibility.Role.scrollBar.rawValue:
          return []
        case NSAccessibility.Role.group.rawValue, NSAccessibility.Role.scrollArea.rawValue:
          return words(in: child)
        default:
          let said = ["accessibilityLabel", "accessibilityTitle", "accessibilityValue", "accessibilityHelp"]
            .filter { child.responds(to: NSSelectorFromString($0)) }
            .compactMap { child.value(forKey: $0) }
            .compactMap { ($0 as? NSAttributedString)?.string ?? $0 as? String }
            .filter { !$0.isEmpty }
          return [said.joined(separator: ", ")] + words(in: child)
        }
      }
    }

    // Shows each view in turn, and hands back what `look` finds there.
    private static func show<Found>(
      _ views: some Sequence<some View>,
      size: CGSize,
      look: (NSView) -> Found
    ) -> [Found] {
      let frame = CGRect(origin: .zero, size: size)
      let views = views.map { $0.frame(width: size.width, height: size.height, alignment: .top) }
      let hosting = NSHostingView(rootView: views.first)
      let window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: true)
      window.isReleasedWhenClosed = false
      window.contentView = hosting
      defer { window.close() }
      return views.map { view in
        hosting.rootView = view
        hosting.layoutSubtreeIfNeeded()
        return look(hosting)
      }
    }

    private static func controls<Control: NSView>(_ control: Control.Type, in view: NSView) -> [Control] {
      view.subviews.flatMap { child in
        [child as? Control].compactMap(\.self) + controls(control, in: child)
      }
    }
  }
#endif
