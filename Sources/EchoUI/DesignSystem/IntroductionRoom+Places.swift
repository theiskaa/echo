import SwiftUI

/// Where a page's parts stand, given how tall each is. Each stands at one height on every page of a room. Only words
/// too tall for their place push down what is under them, and what doesn't fit scrolls in the middle.
extension IntroductionRoom {
  /// Places a page's parts.
  ///
  /// - Parameter parts: What the page has, and how tall each part is.
  /// - Returns: Where they stand.
  func places(for parts: IntroductionParts) -> IntroductionPlaces {
    if isBeside {
      beside(parts)
    } else if parts.isWelcome {
      welcome(parts)
    } else {
      page(parts)
    }
  }

  // The welcome, at its measures where they keep the foot clear; else one group between the room's top and the foot.
  private func welcome(_ parts: IntroductionParts) -> IntroductionPlaces {
    let foot = foot(parts)
    let end = foot.minY - IntroductionLayout.clear
    let top = top(hasBack: parts.hasBack)
    let line = measures.welcomeTitle + parts.title + measures.welcomeLine
    let scale = rules.pick(mac: IntroductionLayout.macGroupMark, mobile: IntroductionLayout.groupMark)
    let isDrawn = !rules.pick(mac: isLow, mobile: false) && line + parts.line <= end
    let group =
      isDrawn
      ? Group(
        mark: mark(measures.welcome.middle, side: measures.welcome.side),
        title: across(words, top: measures.welcomeTitle, height: parts.title),
        line: across(words, top: line, height: parts.line)
      )
      : group(parts, in: top...max(top, end), mark: EchoLayout.square * scale, gap: IntroductionLayout.groupLine)
    return IntroductionPlaces(
      mark: group.mark,
      title: group.title,
      line: group.line,
      middle: across(column, top: end, height: 0),
      foot: foot,
      least: top + parts.title + IntroductionLayout.groupLine + parts.line + size.height - end
    )
  }

  // A page: the mark and its words, the middle under them, and the foot. The Mac's low window has no small mark.
  private func page(_ parts: IntroductionParts) -> IntroductionPlaces {
    let foot = foot(parts)
    let end = foot.minY - IntroductionLayout.clear
    let line = measures.title + parts.title + measures.line
    let start = max(measures.middle, line + parts.line + IntroductionLayout.clear)
    let lane = middle(inHalves: parts.inHalves, showsPicture: true)
    let hasMark = rules.pick(mac: !isLow, mobile: true)
    return IntroductionPlaces(
      mark: hasMark ? mark(measures.small.middle, side: measures.small.side) : nil,
      title: across(
        words.middle,
        titleWidth(hasBack: parts.hasBack),
        down: measures.title...measures.title + parts.title
      ),
      line: across(words, top: line, height: parts.line),
      middle: across(lane.centre, lane.room.width, down: clearOfFold(start...max(start, end), needs: parts.middle)),
      foot: foot,
      least: start + min(parts.middle, IntroductionLayout.leastMiddle) + size.height - end
    )
  }

  // A low room on iOS: the mark and the words in its leading half, the welcome's in the middle of the height and a
  // page's from one height, and in the other half the middle, over the foot.
  private func beside(_ parts: IntroductionParts) -> IntroductionPlaces {
    let top = max(insets.top, measures.side)
    let foot = foot(parts)
    let last = max(top, foot.maxY)
    let first = min(self.top(hasBack: parts.hasBack), last)
    let side = parts.isWelcome ? IntroductionLayout.groupMark : IntroductionLayout.groupSmall
    let group = group(
      parts,
      in: first...last,
      mark: EchoLayout.square * side,
      gap: measures.line,
      title: parts.isWelcome ? nil : (top + last) / 2 - IntroductionLayout.besideTitle
    )
    let words = parts.title + measures.line + parts.line + self.top(hasBack: parts.hasBack)
    let gap = parts.middle > 0 ? IntroductionLayout.clear : 0
    let others = top + min(parts.middle, IntroductionLayout.leastMiddle) + gap + parts.foot
    let end = max(top, foot.minY - IntroductionLayout.clear)
    return IntroductionPlaces(
      mark: group.mark,
      title: group.title,
      line: group.line,
      middle: across(column, top: top, height: end - top),
      foot: foot,
      least: max(words, others) + size.height - last
    )
  }

  // The mark over the words in a stretch down the room, or the words alone where the two don't fit: in its middle, or
  // with the title at a height of its own where the words leave it that.
  private func group(
    _ parts: IntroductionParts,
    in down: ClosedRange<CGFloat>,
    mark side: CGFloat,
    gap: CGFloat,
    title: CGFloat? = nil
  ) -> Group {
    let words = parts.title + gap + parts.line
    let over = side + IntroductionLayout.groupTitle
    let shown = over + words <= down.length ? over : 0
    let wanted = title ?? down.middle + (shown - words) / 2
    let start = max(down.lowerBound + shown, min(down.upperBound - words, wanted))
    return Group(
      mark: shown > 0 ? mark(start - over + side / 2, side: side) : nil,
      title: across(self.words, top: start, height: parts.title),
      line: across(self.words, top: start + parts.title + gap, height: parts.line)
    )
  }

  private func foot(_ parts: IntroductionParts) -> CGRect {
    across(buttons, top: size.height - footInset - parts.foot, height: parts.foot)
  }

  private func mark(_ middle: CGFloat, side: CGFloat) -> CGRect {
    CGRect(x: words.middle - side / 2, y: middle - side / 2, width: side, height: side)
  }

  private func across(_ lane: ClosedRange<CGFloat>, top: CGFloat, height: CGFloat) -> CGRect {
    CGRect(x: lane.lowerBound, y: top, width: lane.length, height: height)
  }

  private func across(_ centre: CGFloat, _ width: CGFloat, down: ClosedRange<CGFloat>) -> CGRect {
    CGRect(x: centre - width / 2, y: down.lowerBound, width: width, height: down.length)
  }

  // The part of a stretch on the side of a fold across the room with more of it, where the fold would cut what stands
  // there.
  private func clearOfFold(_ down: ClosedRange<CGFloat>, needs: CGFloat) -> ClosedRange<CGFloat> {
    guard let fold = foldAcross, fold.maxY > down.lowerBound, fold.minY < min(down.upperBound, down.lowerBound + needs)
    else {
      return down
    }
    let over = down.lowerBound...max(down.lowerBound, fold.minY)
    let under = min(down.upperBound, fold.maxY)...down.upperBound
    return under.length > over.length ? under : over
  }

  // The mark over the words, as they stand together.
  private struct Group {
    var mark: CGRect?
    var title: CGRect
    var line: CGRect
  }
}
