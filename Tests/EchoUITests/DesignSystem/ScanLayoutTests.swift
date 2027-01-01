import SwiftUI
import Testing

@testable import EchoUI

struct ScanLayoutTests {
  @Test("the sheet fits its bar, what stands under it, and a margin at its foot")
  func fitsWhatItShows() {
    let words: CGFloat = 96
    let height = ScanLayout.fittedHeight(
      bar: 56,
      content: ScanLayout.camera + words,
      least: ScanLayout.camera,
      foot: .zero
    )
    #expect(height == 56 + ScanLayout.camera + words + Spacing.l)
    #expect(ScanLayout.fittedHeight(bar: 56, content: 120.4, least: .zero, foot: .zero) == 176 + Spacing.l)
  }

  @Test("the room the system keeps at the sheet's foot counts toward its margin")
  func footCountsTowardMargin() {
    #expect(ScanLayout.fittedHeight(bar: 56, content: 120, least: .zero, foot: 34) == 176)
    #expect(ScanLayout.fittedHeight(bar: 56, content: 120, least: .zero, foot: Spacing.l / 2) == 176 + Spacing.l / 2)
  }

  @Test("a measure from before what the sheet shows is laid out leaves its height as it was")
  func unlaidIgnored() {
    #expect(ScanLayout.fittedHeight(bar: 56, content: .zero, least: .zero, foot: .zero) == nil)
    #expect(ScanLayout.fittedHeight(bar: .zero, content: 120, least: .zero, foot: .zero) == nil)
    #expect(
      ScanLayout.fittedHeight(bar: 56, content: ScanLayout.camera - 1, least: ScanLayout.camera, foot: .zero) == nil
    )
  }

  @Test("the camera's page takes the whole width only where it starts below a folded phone's clock")
  func wholeWidth() {
    #expect(ScanLayout.takesWholeWidth(text: ScanLayout.widestText, isLow: false))
    #expect(!ScanLayout.takesWholeWidth(text: .accessibility1, isLow: false))
    #expect(!ScanLayout.takesWholeWidth(text: .large, isLow: true))
  }

  @Test("with the camera the sheet is never below the camera under the bar")
  func neverASliver() {
    let height = ScanLayout.fittedHeight(bar: 1, content: ScanLayout.camera, least: ScanLayout.camera, foot: 34)
    #expect((height ?? .zero) > ScanLayout.camera)
  }
}
