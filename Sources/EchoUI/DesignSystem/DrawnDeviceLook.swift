import SwiftUI

/// How a device is drawn with plain shapes: every measure a share of its width, so it is the same at every size.
struct DrawnDeviceLook: Equatable, Sendable {
  /// How wide its screen stands with its edge: a MacBook's base reaches past its lid.
  let face: CGFloat
  /// How tall that is.
  let height: CGFloat
  /// The edge round the screen, and the corner outside it.
  let edge: CGFloat
  let corner: CGFloat
  /// The height of a MacBook's base under the lid; 0 for a device with none.
  let base: CGFloat

  static let mac = DrawnDeviceLook(face: 0.84, height: 0.55, edge: 0.013, corner: 0.03, base: 0.026)
  /// On its side.
  static let iPad = DrawnDeviceLook(face: 1, height: 0.72, edge: 0.035, corner: 0.06, base: 0)
  static let iPhone = DrawnDeviceLook(face: 1, height: 2.08, edge: 0.05, corner: 0.17, base: 0)
}
