import AppKit
import EchoHost
import EchoViewer
import Testing

@testable import EchoMac

extension PicturePane {
  /// A pane in no window.
  ///
  /// - Parameters:
  ///   - preferences: The person's choices.
  ///   - leftOut: Echo's windows a shared picture leaves out.
  ///   - events: Whoever runs its visits: nobody, unless a test listens.
  /// - Returns: The pane.
  static func bare(
    _ preferences: Preferences,
    leftOut: HiddenWindows = HiddenWindows(),
    events: PaneEvents = .none
  ) -> PicturePane {
    PicturePane(preferences: preferences, leftOut: leftOut, events: events, window: .none, heldFlags: { _ in [] })
  }

  // Draws a picture of `generation` in the pane.
  func drawSample(_ generation: UInt32, width: Int = 8, qp: UInt8 = 22) throws {
    placing.drawn.drew(try Self.sample(width: width), PictureTag(generation: generation, frame: 1, qp: qp))
  }

  // A picture, all clear.
  static func sample(width: Int = 8) throws -> CGImage {
    let context = try #require(
      CGContext(
        data: nil,
        width: width,
        height: 8,
        bitsPerComponent: 8,
        bytesPerRow: .zero,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue
      )
    )
    return try #require(context.makeImage())
  }
}
