import SwiftUI

#if os(macOS)
  typealias PlatformColor = NSColor
#else
  typealias PlatformColor = UIColor

  extension UIColor {
    static var controlAccentColor: UIColor { .tintColor }
    static var labelColor: UIColor { .label }
    static var secondaryLabelColor: UIColor { .secondaryLabel }
    static var tertiaryLabelColor: UIColor { .tertiaryLabel }
    static var windowBackgroundColor: UIColor { .systemGroupedBackground }
  }
#endif
