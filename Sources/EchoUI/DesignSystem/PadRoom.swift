import SwiftUI

/// Where the picture and the trackpad stand in the picture's room while a zoom past Fit grows the picture: the pad
/// stays under it and gives up to the picture only what the picture grew by, so a pinch passing Fit moves nothing at
/// once, until the pad is its least height (``TouchLayout/padLeast``, or ``TouchLayout/padLeastWide`` on a pad as wide
/// as an iPad's), where it stays however deep the zoom; the picture's room is what is left above it, across the whole
/// room. The pad keeps its sides from Fit. A keyboard up wins: the pad ends ``PictureRoom/gap`` above what stands on
/// it, shrinking past its least before the picture gives up the room it had at Fit, and goes where too
/// little is left to use (``TouchLayout/padShortest(across:)``). There is a pad past Fit only where there is one at Fit
/// (``DeckRule``), so a phone held sideways keeps its picture beside nothing. Where a fold makes two halves
/// (``FoldHalves``) the picture grows no further than the fold, and the pad under it stays as it is. It asks the room,
/// never the device. Pure.
public enum PadRoom {
  /// The picture's room and the pad's frame at `zoom`.
  ///
  /// - Parameters:
  ///   - room: The picture's room, as at Fit (``PictureRoom/fitting``).
  ///   - display: The shown display's shape.
  ///   - zoom: How many times Fit the zoom is; under 1 counts as Fit.
  ///   - cover: The top of what stands at the room's foot past the keys row, the strip over it or a keyboard, as a
  ///     height in the room (``PictureRoom/cover``); nil while neither shows.
  ///   - halves: The halves a fold across the room makes; nil for none.
  /// - Returns: The picture's room from the room's top, and the pad under it, nil where a keyboard leaves it too
  ///   little; nil where no pad stands under the picture at Fit.
  public static func split(
    in room: CGSize,
    display: CGSize,
    zoom: CGFloat,
    cover: CGFloat? = nil,
    halves: FoldHalves? = nil
  ) -> (picture: CGRect, pad: CGRect?)? {
    let screen = CGSize(width: room.width, height: halves?.screen ?? room.height)
    let fitted = PictureFit.frame(display: display, in: screen, top: true)
    guard DeckRule.frame(in: room, picture: fitted, halves: halves) != nil else {
      return nil
    }
    guard halves == nil else {
      let height = min(screen.height, fitted.height * max(1, zoom))
      let picture = CGRect(x: .zero, y: .zero, width: room.width, height: height)
      return (picture, DeckRule.frame(in: room, picture: picture, cover: cover, halves: halves))
    }
    let foot = cover.map { min(room.height, $0 - PictureRoom.gap) } ?? room.height
    let grown = fitted.minY + fitted.height * max(1, zoom)
    let most = foot - PictureRoom.gap - least(across: fitted.width)
    let height = min(room.height, max(fitted.maxY, min(grown, most)))
    let picture = CGRect(x: .zero, y: .zero, width: room.width, height: height)
    let top = height + PictureRoom.gap
    guard foot - top >= TouchLayout.padShortest(across: fitted.width) else {
      return (picture, nil)
    }
    return (picture, CGRect(x: fitted.minX, y: top, width: fitted.width, height: foot - top))
  }

  /// The least height a zoom leaves a pad.
  ///
  /// - Parameter width: The pad's width.
  /// - Returns: The height.
  static func least(across width: CGFloat) -> CGFloat {
    width >= TouchLayout.padWide ? TouchLayout.padLeastWide : TouchLayout.padLeast
  }
}
