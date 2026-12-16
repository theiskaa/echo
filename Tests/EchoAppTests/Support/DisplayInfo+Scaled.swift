import CoreGraphics
import EchoWire

extension DisplayInfo {
  /// The display as large in this Mac's points on a screen of `scale` pixels for each point as it is at one: its
  /// pixels so many times its own.
  ///
  /// - Parameter scale: The pixels for each of this Mac's points.
  /// - Returns: The display.
  func scaled(by scale: CGFloat) -> DisplayInfo {
    DisplayInfo(
      id: id,
      name: name,
      pixelWidth: UInt32(CGFloat(pixelWidth) * scale),
      pixelHeight: UInt32(CGFloat(pixelHeight) * scale),
      pointWidth: pointWidth,
      pointHeight: pointHeight
    )
  }
}
