import SwiftUI

/// Where a page's parts stand from side to side.
extension IntroductionRoom {
  /// From side to side, all a page may use.
  var span: ClosedRange<CGFloat> {
    let left = max(measures.side, insets.leading)
    let right = size.width - max(measures.side, insets.trailing)
    return left...max(left, right)
  }

  /// The two halves of ``span``, either side of the fold where one runs down the room.
  private var sides: (leading: ClosedRange<CGFloat>, trailing: ClosedRange<CGFloat>) {
    let middle = foldDown?.midX ?? (span.lowerBound + span.upperBound) / 2
    let gap = max(IntroductionLayout.halvesGap, foldDown?.width ?? 0)
    let leading = span.lowerBound...max(span.lowerBound, middle - gap / 2)
    let trailing = min(span.upperBound, middle + gap / 2)...span.upperBound
    return (leading, trailing)
  }

  /// Where the words stand: beside the middle, in a low room; else over it, clear of a fold.
  var words: ClosedRange<CGFloat> {
    isBeside ? sides.leading : clearOfFold
  }

  /// Where the middle stands where it is one column, over the foot: a card's width in a wide room on iOS, and else all
  /// there is.
  var column: ClosedRange<CGFloat> {
    let room = isBeside ? sides.trailing : clearOfFold
    switch rules {
    case .mac:
      return room
    case .mobile:
      let most = isWide && !isBeside ? IntroductionLayout.column : IntroductionLayout.narrowColumn
      return room.centred(min(room.length, most))
    }
  }

  /// Where the foot's buttons stand: as wide as the column, but in a wide room on iOS, where they are narrower.
  var buttons: ClosedRange<CGFloat> {
    let isNarrower = rules.pick(mac: false, mobile: isWide && !isBeside)
    return isNarrower ? column.centred(min(column.length, IntroductionLayout.footColumn)) : column
  }

  /// The half with more room, where a fold runs down the page; else all of it.
  private var clearOfFold: ClosedRange<CGFloat> {
    guard foldDown != nil else {
      return span
    }
    return sides.trailing.length > sides.leading.length ? sides.trailing : sides.leading
  }

  /// The widest a page's title is: all the words have, or as much as leaves Back clear where the two stand in one row,
  /// as on iPhone Duo's cover, whose camera puts Back lower than it was drawn.
  ///
  /// - Parameter hasBack: Whether the page has Back.
  /// - Returns: The width.
  func titleWidth(hasBack: Bool) -> CGFloat {
    let beside = hasBack && !isBeside && measures.title < back.y + IntroductionLayout.back
    guard rules.pick(mac: false, mobile: beside) else {
      return words.length
    }
    return min(words.length, (words.middle - back.x - IntroductionLayout.back - IntroductionLayout.clear) * 2)
  }

  /// The widest the line under a title is.
  ///
  /// - Parameter welcome: Whether it is the welcome's.
  /// - Returns: The width.
  func lineWidth(welcome: Bool) -> CGFloat {
    switch rules {
    case .mac: welcome ? min(words.length, IntroductionLayout.macWelcomeWords) : words.length
    case .mobile: min(words.length, isWide && !isBeside ? IntroductionLayout.wideWords : IntroductionLayout.words)
    }
  }

  /// The room for a page's middle, and where across the page it stands.
  ///
  /// - Parameters:
  ///   - inHalves: Whether the page has two cards, which stand beside each other where the room is wide.
  ///   - showsPicture: Whether there is room for its picture.
  /// - Returns: The room, and its middle across.
  func middle(inHalves: Bool, showsPicture: Bool) -> (room: IntroductionMiddle, centre: CGFloat) {
    let isSplit = isWide && !isBeside && rules.pick(mac: true, mobile: inHalves)
    guard isSplit else {
      let width = column.length
      let room = IntroductionMiddle(
        width: width,
        isSplit: false,
        half: width,
        gap: rules.pick(mac: IntroductionLayout.halvesGap, mobile: IntroductionLayout.stackedGap),
        halfHeight: 0,
        showsPicture: showsPicture,
        isBeside: isBeside
      )
      return (room, column.middle)
    }
    let least = min(sides.leading.length, sides.trailing.length)
    let half = rules.pick(mac: least, mobile: min(least, IntroductionLayout.column))
    let gap = sides.trailing.lowerBound - sides.leading.upperBound
    let room = IntroductionMiddle(
      width: half * 2 + gap,
      isSplit: true,
      half: half,
      gap: gap,
      halfHeight: rules.pick(mac: showsPicture ? IntroductionLayout.macHalfHeight : 0, mobile: 0),
      showsPicture: showsPicture,
      isBeside: false
    )
    return (room, (sides.leading.upperBound + sides.trailing.lowerBound) / 2)
  }

  /// The middle of a page that scrolls as a whole: one column under the words, as wide as they are.
  var scrolled: IntroductionMiddle {
    let room = isBeside ? span : clearOfFold
    let most = IntroductionLayout.column * 2 + IntroductionLayout.halvesGap
    let width = rules.pick(mac: room.length, mobile: min(room.length, most))
    return IntroductionMiddle(
      width: width,
      isSplit: false,
      half: width,
      gap: IntroductionLayout.stackedGap,
      halfHeight: 0,
      showsPicture: false,
      isBeside: false
    )
  }

  /// Down the middle of the room, the fold, where there is one.
  private var foldDown: CGRect? {
    fold.flatMap { $0.height > $0.width ? $0 : nil }
  }
}
