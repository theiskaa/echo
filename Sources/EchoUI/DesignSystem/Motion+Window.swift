import SwiftUI

extension Motion {
  /// The one spring the sidebar slides on (``slide``) and the main window moves on as it takes a picture's shape or
  /// goes back: no bounce, over ``slideDuration``. The window's frame follows it through Core Animation with the same
  /// mass, stiffness and damping, so the window's edges and the sidebar's travel together from the first frame to the
  /// last.
  public static let slideSpring = Spring(duration: slideDuration, bounce: 0)
}
