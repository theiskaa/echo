import AppKit
import EchoUI
import SwiftUI

/// The glyph's images: the Echo mark as a template, so it takes the menu bar's own colour; and while Macs are
/// connected, on a capsule in the status colour, like the camera and screen recording indicators. The mark itself never
/// takes that colour: at 13 pt on the menu bar's own ground, blue on grey was hard to make out.
enum MenuGlyph {
  // A rep for 1x and 2x screens.
  private static let scales = [1.0, 2.0]

  static let idle = template(active: false)
  static let sharing = template(active: true)
  // The mark on the capsule, drawn once.
  private static let onCapsule = template(active: true, height: PanelLayout.glyphCapsuleMark)

  /// The image for a state; connecting is the idle mark, breathing, and not shared the sharing mark, dim.
  ///
  /// - Parameters:
  ///   - state: What the glyph says.
  ///   - color: The status colour.
  /// - Returns: The image.
  static func image(_ state: GlyphState, in color: StatusColor) -> NSImage {
    switch state {
    case .idle, .connecting: idle
    case .sharing, .notShared: sharing
    case .visiting, .inUse, .hearing: capsule(color)
    }
  }

  private static func template(active: Bool, height: CGFloat = PanelLayout.glyph) -> NSImage {
    let image = render(mark(active: active, height: height, color: Colors.glyphTemplate), size: markSize(height))
    image.isTemplate = true
    return image
  }

  // The capsule and the mark on it take their colours as they are drawn, so both follow a switch between light and
  // dark. The mark is tinted in a layer of its own, so the ink lands on it alone and not on the capsule under it.
  private static func capsule(_ color: StatusColor) -> NSImage {
    let drawn = onCapsule
    let padding = PanelLayout.glyphCapsulePadding
    let size = CGSize(width: drawn.size.width + padding * 2, height: PanelLayout.glyphCapsule)
    let (fill, ink) = (color.capsule, color.capsuleInk)
    return NSImage(size: size, flipped: false) { bounds in
      guard let context = NSGraphicsContext.current?.cgContext else {
        return false
      }
      fill.setFill()
      NSBezierPath(roundedRect: bounds, xRadius: bounds.height / 2, yRadius: bounds.height / 2)
        .fill()
      let place = NSRect(
        origin: NSPoint(x: padding, y: (bounds.height - drawn.size.height) / 2),
        size: drawn.size
      )
      context.beginTransparencyLayer(auxiliaryInfo: nil)
      drawn.draw(in: place)
      ink.setFill()
      place.fill(using: .sourceAtop)
      context.endTransparencyLayer()
      return true
    }
  }

  private static func markSize(_ height: CGFloat) -> CGSize {
    let width = height * EchoMark.box.width / EchoMark.box.height
    return CGSize(width: width.rounded(), height: height)
  }

  private static func mark(active: Bool, height: CGFloat, color: Color) -> some View {
    let square = height * EchoMark.square / EchoMark.box.height
    let size = markSize(height)
    return EchoMark(active: active)
      .foregroundStyle(color)
      .frame(width: square, height: square)
      .frame(width: size.width, height: size.height)
      .clipped()
  }

  // A rep for each screen scale. If drawing fails, a system symbol keeps the item visible.
  private static func render(_ view: some View, size: CGSize) -> NSImage {
    let image = NSImage(size: size)
    for scale in scales {
      let renderer = ImageRenderer(content: view)
      renderer.scale = scale
      if let cgImage = renderer.cgImage {
        let rep = NSBitmapImageRep(cgImage: cgImage)
        rep.size = size
        image.addRepresentation(rep)
      }
    }
    guard !image.representations.isEmpty else {
      return NSImage(systemSymbolName: "circle.circle", accessibilityDescription: nil) ?? image
    }
    return image
  }
}
