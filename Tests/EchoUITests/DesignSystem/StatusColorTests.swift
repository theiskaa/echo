import SwiftUI
import Testing

@testable import EchoUI

@MainActor
struct StatusColorTests {
  // The least contrast a mark or a short word keeps against the colour under it.
  private static let least = 3.0

  @Test("what stands on each status color reads at least 3 to 1 against it, in light and dark, and in more contrast")
  func inkReads() {
    for color in StatusColor.allCases {
      for look in Self.looks {
        let (ink, fill) = (luminance(color.inkPlatform, in: look), luminance(color.fillPlatform, in: look))
        #expect((max(ink, fill) + 0.05) / (min(ink, fill) + 0.05) >= Self.least, "\(color) in \(look)")
      }
    }
  }

  #if os(macOS)
    private static let looks: [NSAppearance.Name] = [
      .aqua, .darkAqua, .accessibilityHighContrastAqua, .accessibilityHighContrastDarkAqua,
    ]

    // The colour's relative luminance as an appearance draws it.
    private func luminance(_ color: NSColor, in look: NSAppearance.Name) -> Double {
      var settled = color
      let appearance = NSAppearance(named: look)
      appearance?.performAsCurrentDrawingAppearance {
        settled = color.usingColorSpace(.sRGB) ?? color
      }
      return luminance(settled)
    }
  #else
    private static let looks = [UIUserInterfaceStyle.light, .dark].flatMap { style in
      [UIAccessibilityContrast.normal, .high].map { contrast in
        UITraitCollection { traits in
          traits.userInterfaceStyle = style
          traits.accessibilityContrast = contrast
        }
      }
    }

    // The colour's relative luminance as a look draws it.
    private func luminance(_ color: UIColor, in look: UITraitCollection) -> Double {
      luminance(color.resolvedColor(with: look))
    }
  #endif

  private func luminance(_ settled: PlatformColor) -> Double {
    let drawn = Color(platform: settled)
      .resolve(in: EnvironmentValues())
    return 0.2126 * Double(drawn.linearRed) + 0.7152 * Double(drawn.linearGreen) + 0.0722 * Double(drawn.linearBlue)
  }
}
