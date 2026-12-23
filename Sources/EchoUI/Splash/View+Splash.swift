import SwiftUI

extension View {
  /// Echo's splash over this view, a window's root, once. The view is laid out under it from the start and waits for
  /// nothing.
  ///
  /// - Parameters:
  ///   - run: Where the splash is.
  ///   - ended: Called once it is over, however it ends; at once where there is none.
  /// - Returns: The view, with the splash over it until it is over.
  public func splash(_ run: SplashRun, ended: @escaping () -> Void = {}) -> some View {
    SplashView(run: run, ended: ended, page: self)
  }
}
