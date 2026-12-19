import SwiftUI

extension StageStand {
  /// The rail and the picture's room on a page, or nil where the picture stands under the bar with the row at its
  /// foot.
  ///
  /// - Parameters:
  ///   - page: The page's whole size, its safe area included.
  ///   - insets: The window's safe area.
  ///   - key: A key's height, as scaled, which the rail's width follows.
  ///   - row: The keys row's height, as it stands at the picture's foot without the rail.
  ///   - leftHanded: Whether the person chose Left Hand, which puts the rail on the trailing side.
  ///   - toEdge: Whether the picture's room runs to the page's outer edge rather than its safe area.
  /// - Returns: Where they stand; nil where the rail gives the picture too little more.
  public static func rail(
    page: CGSize,
    insets: EdgeInsets,
    key: CGFloat,
    row: CGFloat,
    leftHanded: Bool,
    toEdge: Bool = false
  ) -> StageStand? {
    let width = RailLayout.width(key: key)
    let edge = WindowChrome.cardInset
    let under = CGSize(
      width: page.width - max(edge, insets.leading) - max(edge, insets.trailing),
      height: page.height - insets.top - RailLayout.barReach - row - PictureRoom.gap - max(edge, insets.bottom)
    )
    let beside = CGSize(
      width: page.width - insets.leading - insets.trailing - width - RailLayout.gap,
      height: page.height
    )
    guard under.width > .zero, under.height > .zero, beside.width > .zero, beside.height > .zero,
      area(in: beside) >= area(in: under) * RailLayout.gain
    else {
      return nil
    }
    let side: Side = leftHanded ? .trailing : .leading
    let top = max(insets.top, RailLayout.inset)
    let rail = CGRect(
      x: side == .leading ? insets.leading : page.width - insets.trailing - width,
      y: top,
      width: width,
      height: page.height - top - RailLayout.inset
    )
    let picture: CGRect
    switch side {
    case .leading:
      let start = rail.maxX + RailLayout.gap
      picture = CGRect(
        x: start,
        y: .zero,
        width: (toEdge ? page.width : page.width - insets.trailing) - start,
        height: page.height
      )
    case .trailing:
      let start = toEdge ? .zero : insets.leading
      picture = CGRect(x: start, y: .zero, width: rail.minX - RailLayout.gap - start, height: page.height)
    }
    return StageStand(side: side, rail: rail, picture: picture)
  }

  // The area a Mac of the usual shape has at Fit in a room.
  private static func area(in room: CGSize) -> CGFloat {
    let fitted = PictureFit.frame(display: RailLayout.usualDisplay, in: room)
    return fitted.width * fitted.height
  }
}
