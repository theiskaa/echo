import CoreGraphics
import Testing

@testable import EchoUI

struct QRCodeFigureTests {
  // Every side a QR code of versions 1 to 13 has, the longest invite's at level Q.
  private let sides = Array(stride(from: 21, through: 69, by: 4))

  private func figure(side: Int) throws -> QRCodeFigure {
    try QRCodeFigure(#require(QRModules(side: side, dark: Array(repeating: true, count: side * side))))
  }

  @Test("the clear circle for Echo's mark leaves out at most 7% of a code, and a pairing code's at least 6%")
  func cover() throws {
    for side in sides {
      let cleared = QRCodeFigure.cleared(side: side, radius: try figure(side: side).markRadius)
      #expect(Double(cleared) <= QRCodeLook.markCover * Double(side * side))
    }
    // The usual invite's code and the longest's.
    for side in [49, 69] {
      let cleared = QRCodeFigure.cleared(side: side, radius: try figure(side: side).markRadius)
      #expect(Double(cleared) >= 0.06 * Double(side * side))
    }
  }

  @Test("the clear circle never reaches a corner mark, and the corner marks draw no dots")
  func eyesKept() throws {
    for side in sides {
      let figure = try figure(side: side)
      for row in 0..<side {
        for column in 0..<side where figure.isInEye(row: row, column: column) {
          #expect(!figure.isUnderMark(row: row, column: column))
        }
      }
    }
    let figure = try figure(side: 21)
    let lines = 0..<21
    var inEyes = 0
    for row in lines {
      inEyes += lines.count { figure.isInEye(row: row, column: $0) }
    }
    #expect(inEyes == 3 * QRCodeLook.eye * QRCodeLook.eye)
  }

  @Test("Echo's mark sits in the middle of the tile, wholly inside its clear circle")
  func markInside() throws {
    for side in sides {
      let figure = try figure(side: side)
      let module = PairCodeLayout.module(of: side)
      let middle = PairCodeLayout.margin(of: side) + (CGFloat(side) / 2) * module
      #expect(abs(figure.mark.midX - middle) < 0.001)
      #expect(abs(figure.mark.midY - middle) < 0.001)
      // The mark's box, the part of its square it draws in, reaches no further than the circle's edge.
      let scale = figure.mark.width / EchoLayout.square
      let corner = CGPoint(x: EchoLayout.box.width / 2 * scale, y: EchoLayout.box.height / 2 * scale)
      let reach = hypot(corner.x, corner.y)
      #expect(reach <= figure.markRadius * module)
    }
  }
}
