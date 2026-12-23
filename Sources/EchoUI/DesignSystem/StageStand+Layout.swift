import SwiftUI

extension StageStand {
  /// The two rails and the picture's room between them on a page, or nil where the picture stands under the bar with
  /// the row at its foot.
  ///
  /// - Parameters:
  ///   - page: The page's whole size, its safe area included.
  ///   - insets: The window's safe area.
  ///   - reserved: The places the display reserves on the page, as its camera's, each with its margins.
  ///   - key: A key's height, as scaled, which a rail's width follows.
  ///   - row: The keys row's height, as it stands at the picture's foot without the rails.
  ///   - leftHanded: Whether the person chose Left Hand, which puts the keys' rail on the trailing side.
  /// - Returns: Where they stand; nil where the rails give the picture too little more.
  public static func rail(
    page: CGSize,
    insets: EdgeInsets,
    reserved: [CGRect] = [],
    key: CGFloat,
    row: CGFloat,
    leftHanded: Bool
  ) -> StageStand? {
    let width = RailLayout.width(key: key)
    let edge = WindowChrome.cardInset
    let under = CGSize(
      width: page.width - max(edge, insets.leading) - max(edge, insets.trailing),
      height: page.height - max(insets.top, RailLayout.barReach) - row - PictureRoom.gap - max(edge, insets.bottom)
    )
    // Clear of the page's sides where it has no safe area there, as of its top and foot.
    let start = max(insets.leading, RailLayout.inset)
    let end = max(insets.trailing, RailLayout.inset)
    let beside = CGSize(width: page.width - start - end - (width + RailLayout.gap) * 2, height: page.height)
    guard under.width > .zero, under.height > .zero, beside.width > .zero, beside.height > .zero,
      area(in: beside) >= area(in: under) * RailLayout.gain
    else {
      return nil
    }
    let top = max(insets.top, RailLayout.inset)
    var leading = CGRect(x: start, y: top, width: width, height: page.height - top - RailLayout.inset)
    var trailing = leading.offsetBy(dx: beside.width + RailLayout.gap * 2 + width, dy: .zero)
    // Both end over a place reserved low on either, as they begin under one at the page's top, which the safe area
    // holds: the page's foot has none that tells a camera from the home indicator.
    let low = reserved.filter { $0.minY > page.height / 2 && ($0.intersects(leading) || $0.intersects(trailing)) }
    let foot = low.reduce(leading.maxY) { min($0, $1.minY) }
    leading.size.height = foot - top
    trailing.size.height = foot - top
    let picture = CGRect(x: leading.maxX + RailLayout.gap, y: .zero, width: beside.width, height: page.height)
    return leftHanded
      ? StageStand(side: .trailing, rail: trailing, tools: leading, picture: picture)
      : StageStand(side: .leading, rail: leading, tools: trailing, picture: picture)
  }

  /// How far down the rails' room the files card's place at the picture's foot begins, the gap over it included.
  ///
  /// - Parameters:
  ///   - display: The display's size, in any unit: only its shape counts; nil before it is known.
  ///   - rests: Whether the picture rests at Fit, at its room's top, rather than over the whole of it.
  ///   - key: A key's height at the text's size, which the card's height goes by.
  /// - Returns: The distance.
  func filesTop(display: CGSize?, rests: Bool, key: CGFloat) -> CGFloat {
    let shown = PictureFit.frame(display: rests ? display ?? .zero : .zero, in: picture.size, top: true)
    let card = CornerCardLayout.padRoom * key / KeyRowLayout.key
    return shown.maxY - CornerCardLayout.inset - card - rails.minY
  }

  // The area a Mac of the usual shape has at Fit in a room.
  private static func area(in room: CGSize) -> CGFloat {
    let fitted = PictureFit.frame(display: RailLayout.usualDisplay, in: room)
    return fitted.width * fitted.height
  }
}
