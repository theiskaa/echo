import SwiftUI

extension View {
  /// Moves a page of the Mac's Settings in one soft step as something on it comes, goes or grows, such as a problem
  /// under a row: on the whole page, so what it pushes, the group under its own too, moves with it. With Reduce Motion
  /// that takes its place at once.
  ///
  /// - Parameter value: What changes, or whatever holds it.
  /// - Returns: The page, moving as it changes.
  func pageMotion(_ value: some Equatable) -> some View {
    modifier(PageMotion(value: value))
  }

  /// How a problem's own row comes and goes on such a page: it fades in as what it pushes moves, and goes with what
  /// moves back into its place, never drawn over what stands there.
  ///
  /// - Returns: The row.
  func problemTransition() -> some View {
    modifier(ProblemTransition())
  }
}
