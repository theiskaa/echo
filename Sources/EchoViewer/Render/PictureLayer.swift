import CoreGraphics
import Metal
import QuartzCore

/// How the layer a picture is drawn into is set up, the same on every device: the system's GPU, BGRA in sRGB on black,
/// its drawables only drawn into.
public enum PictureLayer {
  // One on screen, one on its way to it and one being drawn: pictures go a refresh apart without waiting for the last
  // to land (`PresentPacing`), so a third keeps drawing from blocking on the layer.
  private static let drawables = 3

  /// Sets up `layer` to draw pictures into.
  ///
  /// - Parameter layer: The layer.
  public static func setUp(_ layer: CAMetalLayer) {
    layer.device = MTLCreateSystemDefaultDevice()
    layer.pixelFormat = .bgra8Unorm
    layer.framebufferOnly = true
    layer.maximumDrawableCount = drawables
    layer.colorspace = CGColorSpace(name: CGColorSpace.sRGB)
    layer.backgroundColor = CGColor(gray: 0, alpha: 1)
  }
}
