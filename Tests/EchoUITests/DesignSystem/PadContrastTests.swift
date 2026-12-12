import SwiftUI
import Testing

@testable import EchoUI

@MainActor
struct PadContrastTests {
  // The least contrast the pad keeps against the page, so its surface reads apart from the room around it.
  private static let least = 1.3

  @Test("the dark pad stands at least 1.3 to 1 against iOS's page, at its top and at its foot")
  func darkPadStandsApart() {
    let page = luminance(Palette.groundRecessed)
    for part in [Palette.padTop, Palette.padFoot] {
      #expect(contrast(luminance(part), page) >= Self.least)
    }
  }

  // The colour's relative luminance in dark.
  private func luminance(_ color: Color) -> Double {
    var dark = EnvironmentValues()
    dark.colorScheme = .dark
    let drawn = color.resolve(in: dark)
    return 0.2126 * Double(drawn.linearRed) + 0.7152 * Double(drawn.linearGreen) + 0.0722 * Double(drawn.linearBlue)
  }

  // The contrast between two relative luminances, the lighter over the darker.
  private func contrast(_ one: Double, _ other: Double) -> Double {
    (max(one, other) + 0.05) / (min(one, other) + 0.05)
  }
}
