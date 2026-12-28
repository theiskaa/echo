import SwiftUI

/// Where a pairing code's parts go on its tile: a dot for each dark module, its three corner marks as a ring round a
/// disc, and a clear circle in its middle for Echo's mark. Modules under the corner marks and the circle draw no dot.
struct QRCodeFigure {
  let modules: QRModules
  /// The clear circle's radius, in modules from the middle module's centre.
  let markRadius: CGFloat
  private let module: CGFloat
  private let margin: CGFloat

  /// Lays out `modules` on the tile, each module the size ``PairCodeLayout`` gives it.
  ///
  /// - Parameter modules: The code.
  init(_ modules: QRModules) {
    self.modules = modules
    module = PairCodeLayout.module(of: modules.side)
    margin = PairCodeLayout.margin(of: modules.side)
    markRadius = Self.markRadius(side: modules.side)
  }

  /// Every dark module outside the corner marks and the clear circle, as a dot.
  var dots: Path {
    Path { path in
      for (index, isDark) in modules.dark.enumerated() where isDark {
        let row = index / modules.side
        let column = index % modules.side
        guard !isInEye(row: row, column: column), !isUnderMark(row: row, column: column) else {
          continue
        }
        let inset = module * QRCodeLook.dotInset
        let place = cell(row: row, column: column)
        path.addEllipse(in: place.insetBy(dx: inset, dy: inset))
      }
    }
  }

  /// The corner marks' rings, each a circle with its hole cut out: fill it even-odd.
  var rings: Path {
    Path { path in
      for eye in eyes {
        path.addEllipse(in: eye)
        path.addEllipse(in: eye.insetBy(dx: module * QRCodeLook.eyeHole, dy: module * QRCodeLook.eyeHole))
      }
    }
  }

  /// The discs inside the corner marks' rings.
  var discs: Path {
    Path { path in
      for eye in eyes {
        path.addEllipse(in: eye.insetBy(dx: module * QRCodeLook.eyeDisc, dy: module * QRCodeLook.eyeDisc))
      }
    }
  }

  /// The square Echo's mark is drawn in, centred on the middle module.
  var mark: CGRect {
    let middle = cell(row: modules.side / 2, column: modules.side / 2)
    let side = markRadius * 2 * module * QRCodeLook.markSquare
    return CGRect(x: middle.midX - side / 2, y: middle.midY - side / 2, width: side, height: side)
  }

  /// Whether a module is part of one of the three corner marks.
  ///
  /// - Parameters:
  ///   - row: The module's row, from the top.
  ///   - column: The module's column, from the left.
  /// - Returns: Whether it is.
  func isInEye(row: Int, column: Int) -> Bool {
    let near = 0..<QRCodeLook.eye
    let far = (modules.side - QRCodeLook.eye)..<modules.side
    let top = near.contains(row)
    let left = near.contains(column)
    return top && left || top && far.contains(column) || far.contains(row) && left
  }

  /// Whether a module's centre is inside the clear circle.
  ///
  /// - Parameters:
  ///   - row: The module's row, from the top.
  ///   - column: The module's column, from the left.
  /// - Returns: Whether it is.
  func isUnderMark(row: Int, column: Int) -> Bool {
    Self.isUnderMark(row: row, column: column, side: modules.side, radius: markRadius)
  }

  private var eyes: [CGRect] {
    let far = modules.side - QRCodeLook.eye
    let span = module * CGFloat(QRCodeLook.eye)
    return [(0, 0), (0, far), (far, 0)].map { row, column in
      let corner = cell(row: row, column: column).origin
      return CGRect(origin: corner, size: CGSize(width: span, height: span))
    }
  }

  private func cell(row: Int, column: Int) -> CGRect {
    CGRect(x: margin + CGFloat(column) * module, y: margin + CGFloat(row) * module, width: module, height: module)
  }

  // The widest circle, on the step, that leaves out no more of the code than its share.
  private static func markRadius(side: Int) -> CGFloat {
    let most = Int(QRCodeLook.markCover * Double(side * side))
    var radius: CGFloat = 1
    while cleared(side: side, radius: radius + QRCodeLook.markStep) <= most {
      radius += QRCodeLook.markStep
    }
    return radius
  }

  /// How many modules a clear circle leaves out.
  ///
  /// - Parameters:
  ///   - side: How many modules the code has a side.
  ///   - radius: The circle's radius, in modules.
  /// - Returns: How many.
  static func cleared(side: Int, radius: CGFloat) -> Int {
    let all = 0..<side
    return all.reduce(0) { count, row in
      count + all.count { isUnderMark(row: row, column: $0, side: side, radius: radius) }
    }
  }

  private static func isUnderMark(row: Int, column: Int, side: Int, radius: CGFloat) -> Bool {
    hypot(CGFloat(column - side / 2), CGFloat(row - side / 2)) <= radius
  }
}
