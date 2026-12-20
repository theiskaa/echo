import Testing

@testable import EchoViewer

struct PictureFileTests {
  @Test("a picture is made here only with both sides positive, none over the longest, and its pixels in the budget")
  func fits() {
    #expect(PictureFile.fits(width: 1, height: 1))
    #expect(PictureFile.fits(width: 8_000, height: 6_000))
    #expect(!PictureFile.fits(width: 0, height: 10))
    #expect(!PictureFile.fits(width: 10, height: -1))
    #expect(!PictureFile.fits(width: PictureFile.longestSide + 1, height: 1))
    #expect(!PictureFile.fits(width: PictureFile.longestSide, height: PictureFile.longestSide))
    #expect(!PictureFile.fits(width: Int.max, height: Int.max))
  }
}
