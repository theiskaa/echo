import SwiftUI

/// Where what comes in from the sides of a picture in full screen stands (``FullScreenSides``): each side in from the
/// glass's edge, clear of a camera there, at the height of the thumb that brought it, between the screen's curved
/// corners and over what stands at its foot. The picture itself keeps clear of nothing. Pure.
enum FullScreenLayout {
  /// The least room between the glass's top or foot and what stands at a side, clear of the screen's curved corners.
  static let corner = Spacing.xxl
  /// The least room between the glass's edge and what stands at a side.
  static let edge = Spacing.m
  /// How far past the glass's edge a side goes, so none of its glass shows there.
  static let beyond = Spacing.l
  /// How far down the glass a side's middle stands: at the thumb of a hand that holds the device upright, and at the
  /// middle of one as low as a phone held sideways.
  static let thumb = 0.58
  static let thumbLow = 0.5
  /// The height from which a hand holds the device by its lower half.
  static let tall: CGFloat = 500
  /// The most the note that says how it works spreads.
  static let noteWidth: CGFloat = 300
  /// The most the panel of the Mac's commands, the card of its windows and the tip beside the keys spread.
  static let panelWidth: CGFloat = 420

  /// What the sides keep clear of, on the whole glass. The safe area alone doesn't say which side of a phone held
  /// sideways its camera is on, so both keep clear, but where the display says where the camera is.
  ///
  /// - Parameters:
  ///   - page: The glass's whole size.
  ///   - insets: The window's safe area.
  ///   - reserved: The places the display reserves on it, as its camera's; none where it doesn't say.
  /// - Returns: The room each side stands in from.
  static func sides(page: CGSize, insets: EdgeInsets, reserved: [CGRect]) -> EdgeInsets {
    let camera = { (span: ClosedRange<CGFloat>) in
      reserved.isEmpty || reserved.contains { $0.minX < span.upperBound && $0.maxX > span.lowerBound }
    }
    return EdgeInsets(
      top: max(corner, insets.top),
      leading: camera(.zero...insets.leading) ? max(edge, insets.leading) : edge,
      bottom: max(corner, insets.bottom),
      trailing: camera(page.width - insets.trailing...page.width) ? max(edge, insets.trailing) : edge
    )
  }

  /// What the sides stand between: the above, over what stands at the glass's foot, as Echo's keyboard with the keys
  /// row on it.
  ///
  /// - Parameters:
  ///   - sides: What they keep clear of (``sides(page:insets:reserved:)``).
  ///   - insets: The window's safe area.
  ///   - foot: How far up from the glass's foot what stands there reaches; zero for nothing.
  /// - Returns: The room each side stands in from.
  static func clear(_ sides: EdgeInsets, insets: EdgeInsets, foot: CGFloat) -> EdgeInsets {
    var clear = sides
    clear.bottom = foot > .zero ? foot + RailLayout.spacing : sides.bottom
    return clear
  }

  /// How far down the room between ``corner`` and the foot a side stands: its middle at the thumb, all of it inside.
  ///
  /// - Parameters:
  ///   - height: The side's height.
  ///   - room: The room's.
  /// - Returns: How far its top is from the room's.
  static func top(of height: CGFloat, in room: CGFloat) -> CGFloat {
    let middle = room * (room > tall ? thumb : thumbLow)
    return max(.zero, min(middle - height / 2, room - height))
  }

  /// How far a side is from where it stands: as far as the finger has it, never further in than it stands nor further
  /// out than out of sight.
  ///
  /// - Parameters:
  ///   - inward: How far in the finger moved it; less than nothing outward.
  ///   - isOut: Whether it stood there as the finger landed.
  ///   - travel: How far it goes to be out of sight.
  /// - Returns: How far from its place, outward.
  static func away(inward: CGFloat, isOut: Bool, travel: CGFloat) -> CGFloat {
    min(max((isOut ? .zero : travel) - inward, .zero), travel)
  }
}
