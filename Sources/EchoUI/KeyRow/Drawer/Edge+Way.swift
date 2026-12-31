import SwiftUI

extension Edge {
  /// The way toward the edge: across toward a side, and down or up toward the foot or the top.
  ///
  /// - Parameters:
  ///   - across: How far across.
  ///   - down: How far down or up.
  /// - Returns: The way.
  func way(_ across: CGFloat, _ down: CGFloat) -> CGSize {
    switch self {
    case .top: CGSize(width: .zero, height: -down)
    case .bottom: CGSize(width: .zero, height: down)
    case .leading: CGSize(width: -across, height: .zero)
    case .trailing: CGSize(width: across, height: .zero)
    }
  }
}
