import CoreGraphics
import Testing

@testable import EchoFront

struct EdgeGlideTests {
  private let shown = CGRect(x: 100, y: 50, width: 400, height: 300)

  @Test("the glide is deepest at the edge and nothing outside the band")
  func deepestAtTheEdge() {
    let middle = EdgeGlide(pointer: CGPoint(x: 300, y: 200), shown: shown)
    #expect(middle.depth == .zero)
    #expect(!middle.isGliding)
    let bandsInnerEdge = EdgeGlide(pointer: CGPoint(x: 476, y: 74), shown: shown)
    #expect(bandsInnerEdge.depth == .zero)
    let halfway = EdgeGlide(pointer: CGPoint(x: 488, y: 200), shown: shown)
    #expect(halfway.depth == CGVector(dx: 0.5, dy: 0))
    #expect(halfway.isGliding)
    let corner = EdgeGlide(pointer: CGPoint(x: 100, y: 350), shown: shown)
    #expect(corner.depth == CGVector(dx: -1, dy: 1))
    let past = EdgeGlide(pointer: CGPoint(x: 90, y: 360), shown: shown)
    #expect(past.depth == CGVector(dx: -1, dy: 1))
  }

  @Test("it moves 1,200 points a second at the edge, and by the square of the depth inside the band")
  func speedBySquare() {
    let edge = EdgeGlide(pointer: CGPoint(x: 500, y: 50), shown: shown)
    #expect(edge.offset(over: 0.5) == CGVector(dx: 600, dy: -600))
    let halfway = EdgeGlide(pointer: CGPoint(x: 112, y: 200), shown: shown)
    #expect(halfway.offset(over: 1) == CGVector(dx: -300, dy: 0))
    let none = EdgeGlide()
    #expect(none.offset(over: 1) == .zero)
  }
}
