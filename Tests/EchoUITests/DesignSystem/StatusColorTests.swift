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
        let (ink, fill) = (drawn(color.inkPlatform, in: look), drawn(color.fillPlatform, in: look))
        #expect(ink.contrast(with: fill) >= Self.least, "\(color) in \(look)")
      }
    }
  }

  #if os(macOS)
    // Without more contrast, which macOS draws only while it is on in System Settings.
    private static let looks: [NSAppearance.Name] = [.aqua, .darkAqua]

    // The colour as an appearance draws it.
    private func drawn(_ color: NSColor, in look: NSAppearance.Name) -> Color.Resolved {
      var settled = color
      let appearance = NSAppearance(named: look)
      appearance?.performAsCurrentDrawingAppearance {
        settled = color.usingColorSpace(.sRGB) ?? color
      }
      return drawn(settled)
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

    // The colour as a look draws it.
    private func drawn(_ color: UIColor, in look: UITraitCollection) -> Color.Resolved {
      drawn(color.resolvedColor(with: look))
    }
  #endif

  private func drawn(_ settled: PlatformColor) -> Color.Resolved {
    Color(platform: settled)
      .resolve(in: EnvironmentValues())
  }
}
