import SwiftUI

/// A page of the keys row's middle keys, the person's or the shortcut keys, standing in its place whether or not it
/// shows, so a swap only fades and moves what is already there and builds nothing as it starts. While the other page
/// shows it is clear, a little off its place, takes no touch and isn't read: the shortcut keys wait under their place
/// and the person's over it, so a swap in rises and a swap back falls. With Reduce Motion the pages only cross-fade.
struct KeysSwapPage: ViewModifier {
  /// Whether it shows.
  let shows: Bool
  /// Whether it waits over its place while it doesn't show, as the person's keys do; else under it.
  let waitsAbove: Bool
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func body(content: Content) -> some View {
    content
      .opacity(shows ? 1 : .zero)
      .offset(y: shows || reduceMotion ? .zero : (waitsAbove ? -Motion.keysSwapRise : Motion.keysSwapRise))
      .allowsHitTesting(shows)
      .environment(\.keysPageHidden, !shows)
  }
}
