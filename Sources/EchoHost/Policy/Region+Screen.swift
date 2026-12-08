import CoreGraphics
import EchoWire

extension Region {
  // The last step across or down: a region's far edge goes no further.
  private static let last = Int(UInt16.max)

  /// The part of a display a rectangle covers, cut to the display's edges and at least one step wide and high, so a
  /// caret with no width still marks its place; nil when the rectangle is off the display.
  ///
  /// - Parameters:
  ///   - rect: The rectangle, in the same global points as the display.
  ///   - display: The display's bounds.
  init?(covering rect: CGRect, on display: CGRect) {
    let left = max(rect.minX, display.minX)
    let right = min(rect.maxX, display.maxX)
    let top = max(rect.minY, display.minY)
    let bottom = min(rect.maxY, display.maxY)
    guard !display.isEmpty, left <= right, top <= bottom, left < display.maxX, top < display.maxY else {
      return nil
    }
    let x = min(Self.step(left - display.minX, of: display.width), Self.last - 1)
    let y = min(Self.step(top - display.minY, of: display.height), Self.last - 1)
    let width = max(1, Self.step(right - display.minX, of: display.width) - x)
    let height = max(1, Self.step(bottom - display.minY, of: display.height) - y)
    self.init(
      x: UInt16(x),
      y: UInt16(y),
      width: UInt16(min(width, Self.last - x)),
      height: UInt16(min(height, Self.last - y))
    )
  }

  /// This part of a display of the given size, in the same units.
  ///
  /// - Parameter size: The whole display's size.
  /// - Returns: The part, from the display's top left.
  func rect(in size: CGSize) -> CGRect {
    CGRect(
      x: Double(x) / Pointer.scale * size.width,
      y: Double(y) / Pointer.scale * size.height,
      width: Double(width) / Pointer.scale * size.width,
      height: Double(height) / Pointer.scale * size.height
    )
  }

  // A distance along a display as steps of a region.
  private static func step(_ distance: Double, of length: Double) -> Int {
    let steps = distance / length * Pointer.scale
    return Int(steps.rounded())
  }
}
