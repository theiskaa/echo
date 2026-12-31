import CoreGraphics
import EchoWire
import Testing

@testable import EchoHost

struct WindowShotTests {
  @Test("the whole window is taken as wide as asked, and its top kept to the shape asked")
  func top() throws {
    let wanted = WindowPictureWanted(ask: 1, window: 2, width: 520, height: 280)
    let shot = try #require(WindowShot(of: CGSize(width: 1_000, height: 800), scale: 2, for: wanted))
    #expect(shot.width == 520 && shot.height == 416 && shot.kept == 280)
  }

  @Test("a window is never drawn above its own pixels, and one shorter than the shape is kept whole")
  func small() throws {
    let wanted = WindowPictureWanted(ask: 1, window: 2, width: 1_000, height: 540)
    let narrow = try #require(WindowShot(of: CGSize(width: 200, height: 400), scale: 2, for: wanted))
    #expect(narrow.width == 400 && narrow.height == 800 && narrow.kept == 216)
    let short = try #require(WindowShot(of: CGSize(width: 1_000, height: 100), scale: 1, for: wanted))
    #expect(short.width == 1_000 && short.height == 100 && short.kept == 100)
    #expect(WindowShot(of: .zero, scale: 2, for: wanted) == nil)
  }
}
