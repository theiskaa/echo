import SwiftUI
import Testing

@testable import EchoUI

@MainActor
struct PadContrastTests {
  // How far the pad stands from the page, a half step: enough to read as its own surface beside its edge, never a
  // panel of its own colour.
  private static let half = 1.02...1.2

  // The least contrast words keep against what they stand on, as small text needs.
  private static let words = 4.5

  @Test("the pad stands a half step lighter than iOS's page, in light and in dark")
  func padIsAHalfStep() {
    for scheme in [ColorScheme.light, .dark] {
      let page = luminance(Palette.groundRecessed, in: scheme)
      let pad = luminance(Palette.padSlab, in: scheme)
      #expect(pad > page)
      #expect(Self.half.contains(contrast(pad, page)))
    }
  }

  @Test("the words on the pad stand at least 4.5 to 1 against it, in light and dark")
  func wordsReadOnThePad() {
    for scheme in [ColorScheme.light, .dark] {
      for ink in [Palette.padInk, Palette.padInkSoft, Palette.padLink] {
        #expect(contrast(luminance(ink, in: scheme), luminance(Palette.padSlab, in: scheme)) >= Self.words)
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
