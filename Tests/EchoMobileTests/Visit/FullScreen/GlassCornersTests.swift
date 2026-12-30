import CoreGraphics
import EchoUI
import Testing

@testable import EchoMobile

struct GlassCornersTests {
  private let glass = CGSize(width: 400, height: 800)

  @Test("only a pointer the corner's curve cuts has a card, and square glass has none")
  func cuts() {
    #expect(corner(at: CGPoint(x: 4, y: 4)) == GlassCorners.Corner(left: true, top: true))
    #expect(corner(at: CGPoint(x: 396, y: 796)) == GlassCorners.Corner(left: false, top: false))
    #expect(corner(at: CGPoint(x: 200, y: 2)) == nil)
    #expect(corner(at: CGPoint(x: 2, y: 400)) == nil)
    #expect(corner(at: CGPoint(x: 55, y: 55)) == nil)
    #expect(GlassCorners.corner(cutting: .zero, glass: glass, radius: .zero) == nil)
  }

  @Test("the card shows the very corner and stands inside the glass", arguments: [true, false], [true, false])
  func card(left: Bool, top: Bool) {
    let corner = GlassCorners.Corner(left: left, top: top)
    let all = CGRect(origin: .zero, size: glass)
    #expect(all.contains(GlassCorners.card(corner, glass: glass)))
    let whole = GlassCorners.inCard(all, corner, glass: glass)
    #expect(abs((left ? whole.minX : whole.maxX - CornerCardLook.size.width)) < 0.01)
    #expect(abs((top ? whole.minY : whole.maxY - CornerCardLook.size.height)) < 0.01)
  }

  @Test("a card shows only once the pictures drawn reach all of its corner")
  func shows() {
    let corner = GlassCorners.Corner(left: true, top: true)
    #expect(GlassCorners.shows(corner, picture: CGRect(x: -100, y: 0, width: 600, height: 800), glass: glass))
    #expect(!GlassCorners.shows(corner, picture: CGRect(x: 60, y: 0, width: 300, height: 800), glass: glass))
  }

  private func corner(at point: CGPoint) -> GlassCorners.Corner? {
    GlassCorners.corner(cutting: point, glass: glass, radius: 62)
  }
}
