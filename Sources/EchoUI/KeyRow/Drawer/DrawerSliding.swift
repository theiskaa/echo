import SwiftUI

/// Moves a part of the drawer, what is on it or its ground (``DrawerCard``), in and out behind the keys as the drawer
/// goes and comes (``KeysDrawer``). What it moves still tells the place it goes to, so a finger held on ⌘ that slides
/// to a command at once finds the one that will be there.
struct DrawerSliding: ViewModifier {
  /// Where the keys are from the drawer.
  let keys: Edge
  /// Between the drawer and the keys.
  let gap: CGFloat
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.drawerStands) private var stands

  func body(content: Content) -> some View {
    // As far as its shade shows.
    let past = gap + 2 * WindowCardLayout.shade
    let slide = DrawerSlide(share: stands || reduceMotion ? 0 : 1, keys: keys, past: past)
    content.modifier(slide.ignoredByLayout())
  }
}
