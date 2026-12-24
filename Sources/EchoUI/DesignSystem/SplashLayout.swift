import SwiftUI

/// The splash's measures, in hundredths of the mark unless they say otherwise.
enum SplashLayout {
  /// How far the disc and the ring each stand from the mark's middle (half of behind.x − front.x).
  static let apart = (EchoLayout.behind.x - EchoLayout.front.x) / 2
  /// How far past the room's corner the ring goes.
  static let beyond: CGFloat = 30
  /// How the ring's thickness grows with its size, as a power.
  static let thickening = 0.24
  /// How far the hole reaches under the ring, and the least hole drawn, in points.
  static let under: CGFloat = 1.5
  static let leastHole: CGFloat = 0.4

  /// How far out the ground's gradient reaches its edge colour, of the way from the middle to a corner.
  static let groundReach: CGFloat = 0.62
  /// How far from the middle a landing is far out, of the way to a corner: the disc then rides there on the ring.
  static let ridesFrom: CGFloat = 0.35

  /// Whether the disc rides to its landing on the ring's edge, as the landing is far from the room's middle.
  ///
  /// - Parameters:
  ///   - disc: Where the disc comes to rest.
  ///   - room: The room the splash covers, in the same space.
  /// - Returns: Whether it does.
  static func rides(to disc: CGRect, in room: CGRect) -> Bool {
    hypot(disc.midX - room.midX, disc.midY - room.midY) > ridesFrom * hypot(room.width, room.height) / 2
  }

  /// A hundredth of the mark, in points: 1.7 in a Mac's window; on iOS by the room, so an iPhone has 1.9, an iPad 2.4,
  /// and iPhone Duo 1.8 on its cover and 2.2 inside.
  static func unit(in room: CGSize) -> CGFloat {
    #if os(macOS)
      1.7
    #else
      room.width >= IntroductionLayout.wideFrom
        ? (room.height >= IntroductionLayout.tallFrom ? 2.4 : 2.2)
        : (room.height >= IntroductionLayout.tallFrom ? 1.9 : 1.8)
    #endif
  }
}
