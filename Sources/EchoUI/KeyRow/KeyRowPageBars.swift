import SwiftUI

/// The two bars across an up arrow's shaft that make it ⇞ (``KeyRowPageArrow``), in the arrow symbol's frame, their
/// ends round as the symbol's strokes are.
struct KeyRowPageBars: Shape {
  func path(in rect: CGRect) -> Path {
    let size = CGSize(width: rect.width * KeyRowLayout.pageBar.width, height: rect.height * KeyRowLayout.pageBar.height)
    let end = CGSize(width: size.height / 2, height: size.height / 2)
    var path = Path()
    for share in [KeyRowLayout.pageBars.lowerBound, KeyRowLayout.pageBars.upperBound] {
      let corner = CGPoint(x: rect.midX - size.width / 2, y: rect.minY + rect.height * share - size.height / 2)
      path.addRoundedRect(in: CGRect(origin: corner, size: size), cornerSize: end, style: .circular)
    }
    return path
  }
}
