import SwiftUI

extension Palette {
  /// The menu bar mark, drawn as a template, so only its shape counts and it takes the menu bar's own colour.
  public static let glyphTemplate = Color.black
  /// The mark on the In use capsule.
  public static let glyphOnCapsule = Color.white
  #if os(macOS)
    /// The In use capsule, like the camera and screen recording indicators: system blue, drawn when shown, so it
    /// follows a switch between light and dark.
    public static let glyphCapsule = NSColor.systemBlue
  #endif
}
