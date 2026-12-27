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
      let page = drawn(Colors.groundRecessed, in: scheme)
      let pad = drawn(Colors.padSlab, in: scheme)
      #expect(pad.luminance > page.luminance)
      #expect(Self.half.contains(pad.contrast(with: page)))
    }
  }

  @Test("the words on the pad stand at least 4.5 to 1 against it, in light and dark")
  func wordsReadOnThePad() {
    for scheme in [ColorScheme.light, .dark] {
      let pad = drawn(Colors.padSlab, in: scheme)
      for ink in [Colors.padInk, Colors.padInkSoft, Colors.padLink] {
        #expect(pad.contrast(with: drawn(ink, in: scheme)) >= Self.words)
      }
    }
  }

  // The colour as an appearance draws it.
  private func drawn(_ color: Color, in scheme: ColorScheme) -> Color.Resolved {
    var environment = EnvironmentValues()
    environment.colorScheme = scheme
    return color.resolve(in: environment)
  }
}
