import AppKit
import EchoUI
import SwiftUI

/// The glyph's images: the Echo mark as a template, so it takes the menu bar's own colour, except In use, a white mark
/// on a system-blue capsule like the camera and screen recording indicators.
enum MenuGlyph {
  // A rep for 1x and 2x screens.
  private static let scales = [1.0, 2.0]

  static let idle = template(active: false)
  static let sharing = template(active: true)
  static let inUse = capsule()

  /// The image for a state; connecting is the idle mark, breathing, and not shared the sharing mark, dim.
  static func image(_ state: GlyphState) -> NSImage {
    switch state {
    case .idle, .connecting: idle
    case .sharing, .notShared: sharing
    case .inUse, .hearing: inUse
    }
  }

  private static func template(active: Bool) -> NSImage {
    let image = render(
      mark(active: active, height: PanelLayout.glyph, color: Palette.glyphTemplate),
      size: markSize(PanelLayout.glyph)
    )
    image.isTemplate = true
    return image
  }

  // The capsule is drawn when shown, so its system blue follows a switch between light and dark; the white mark on it
  // is drawn once.
  private static func capsule() -> NSImage {
    let markSize = markSize(PanelLayout.glyphCapsuleMark)
    let white = render(
      mark(active: true, height: PanelLayout.glyphCapsuleMark, color: Palette.glyphOnCapsule),
      size: markSize
    )
    let padding = PanelLayout.glyphCapsulePadding
    let size = CGSize(width: markSize.width + padding * 2, height: PanelLayout.glyphCapsule)
    return NSImage(size: size, flipped: false) { bounds in
      Palette.glyphCapsule.setFill()
      NSBezierPath(roundedRect: bounds, xRadius: bounds.height / 2, yRadius: bounds.height / 2)
        .fill()
      white.draw(
        in: NSRect(origin: NSPoint(x: padding, y: (bounds.height - markSize.height) / 2), size: markSize)
      )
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
