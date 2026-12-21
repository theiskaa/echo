import SwiftUI

extension GeometryProxy {
  /// The places the display reserves in this room, each with its margins, as the fold of a device partly open or a
  /// camera over the screen: only those in force now, and only the folds where `divisionsOnly` says so.
  ///
  /// - Parameter divisionsOnly: Whether only the places where the display divides count.
  /// - Returns: Each place, in this room's space.
  func reserved(divisionsOnly: Bool = false) -> [CGRect] {
    guard #available(iOS 27.1, macOS 27.1, *) else {
      return []
    }
    let kinds: [ReservedRegion.Kind] = divisionsOnly ? [.division] : [.division, .occlusion]
    return kinds.flatMap { kind in
      reservedRegions(kind: kind)
        .filter(\.isActive)
        .map { region in
          let margins = region.margins
          return CGRect(
            x: region.frame.minX - margins.leading,
            y: region.frame.minY - margins.top,
            width: region.frame.width + margins.leading + margins.trailing,
            height: region.frame.height + margins.top + margins.bottom
          )
        }
    }
  }
}
