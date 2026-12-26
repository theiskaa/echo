import SwiftUI

extension View {
  /// Rings the one chosen in a sidebar whose selection lies flat, only while the person has asked macOS for more
  /// contrast, as its fill is close to the ground's.
  ///
  /// - Parameters:
  ///   - isChosen: Whether it is the one chosen.
  ///   - outline: Its shape.
  /// - Returns: The view, ringed where it is to be.
  func chosenEdge(_ isChosen: Bool, outline: some InsettableShape) -> some View {
    modifier(ChosenEdge(isChosen: isChosen, outline: outline))
  }
}
