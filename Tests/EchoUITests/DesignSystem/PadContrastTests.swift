import SwiftUI
import Testing

@testable import EchoUI

@MainActor
struct PadContrastTests {
  // The least contrast the pad keeps against the page, so its surface reads apart from the room around it.
  private static let least = 1.3

  // The least contrast words keep against what they stand on, as small text needs.
  private static let words = 4.5
  // The least contrast the light pad keeps against the light page, which leaves less room between white and grey.
  private static let leastLight = 1.15

  @Test("the dark pad stands at least 1.3 to 1 against iOS's page, at its top and at its foot")
  func darkPadStandsApart() {
    let page = luminance(Palette.groundRecessed, in: .dark)
    for part in [Palette.padTop, Palette.padFoot] {
      #expect(contrast(luminance(part, in: .dark), page) >= Self.least)
    }
  }

  @Test("the light pad stands at least 1.15 to 1 against iOS's page, at its top and at its foot")
  func lightPadStandsApart() {
    let page = luminance(Palette.groundRecessed, in: .light)
    for part in [Palette.padTop, Palette.padFoot] {
      #expect(contrast(luminance(part, in: .light), page) >= Self.leastLight)
    }
  }

  @Test("the words on the pad stand at least 4.5 to 1 against it, in light and dark, at its top and at its foot")
  func wordsReadOnThePad() {
    for scheme in [ColorScheme.light, .dark] {
      for ink in [Palette.padInk, Palette.padInkSoft, Palette.padLink] {
        for part in [Palette.padTop, Palette.padFoot] {
          #expect(contrast(luminance(ink, in: scheme), luminance(part, in: scheme)) >= Self.words)
        }
      }
    }
  }

  // The colour's relative luminance in an appearance.
  private func luminance(_ color: Color, in scheme: ColorScheme) -> Double {
    var environment = EnvironmentValues()
    environment.colorScheme = scheme
    let drawn = color.resolve(in: environment)
    return 0.2126 * Double(drawn.linearRed) + 0.7152 * Double(drawn.linearGreen) + 0.0722 * Double(drawn.linearBlue)
  }

  // The contrast between two relative luminances, the lighter over the darker.
  private func contrast(_ one: Double, _ other: Double) -> Double {
    (max(one, other) + 0.05) / (min(one, other) + 0.05)
  }
}
