import CoreGraphics
import EchoViewer
import Testing

@testable import EchoMobile

struct PictureSightTests {
  // An iPhone held upright: its picture under the bar, a large sheet from just under the clock, and one a hand high.
  private static let picture = CGRect(x: 8, y: 118, width: 386, height: 241)
  private static let large = CGRect(x: 0, y: 62, width: 402, height: 812)
  private static let small = CGRect(x: 0, y: 300, width: 402, height: 574)

  private static func sight(
    under sheet: CGRect?,
    _ picture: CGRect? = picture,
    replaced: Bool = false
  ) -> PictureSight {
    .under(sheet: sheet, picture: picture, replaced: replaced)
  }

  @Test("a sheet over all of the picture leaves none of it, and one that leaves any of it in sight changes nothing")
  func sheets() {
    #expect(Self.sight(under: Self.large) == .unseen)
    #expect(Self.sight(under: Self.small) == .seen)
    // In full screen the picture goes on above the sheet.
    #expect(Self.sight(under: Self.large, CGRect(x: 0, y: 0, width: 402, height: 874)) == .seen)
  }

  @Test("the picture is back as the sheet starts to go")
  func starts() {
    #expect(Self.sight(under: nil) == .seen)
  }

  @Test("with the list or another page in its place its card's still goes on, but under no sheet")
  func replaced() {
    #expect(Self.sight(under: nil, replaced: true) == .still)
    #expect(Self.sight(under: Self.small, nil, replaced: true) == .unseen)
  }

  @Test("before the stage stands in a window a sheet hides nothing of it")
  func noStage() {
    #expect(Self.sight(under: Self.large, nil) == .seen)
  }
}
