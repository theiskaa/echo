import SwiftUI

/// Where a page's parts stand, given how tall each is. Longer words push down what is under them, and what doesn't
/// fit gives way in turn: the mark goes up, then it goes, and then the middle scrolls.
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
      : group(
        parts,
        in: top...max(top, end),
        mark: EchoLayout.square * scale,
        gap: IntroductionLayout.groupLine
      )
    return IntroductionPlaces(
      mark: group.mark,
      title: group.title,
      line: group.line,
      middle: across(column, top: end, height: 0),
      foot: foot,
      least: top + parts.title + IntroductionLayout.groupLine + parts.line + size.height - end
    )
  }

  // A page: its words, the middle under them, and the foot.
  private func page(_ parts: IntroductionParts) -> IntroductionPlaces {
    let foot = foot(parts)
    let end = foot.minY - IntroductionLayout.clear
    let words = parts.title + measures.line + parts.line
    var title = measures.title
    var mark: CGRect?
    var middle: CGFloat?
    switch parts.mark {
    case .welcome, .small:
      // On iOS the title can't take the small mark's room, so the mark has nothing to give way for.
      let fits = !isLow && title + words + measures.middle + parts.middle <= end
      if rules.pick(mac: fits, mobile: true) {
        mark = self.mark(measures.small.middle, side: measures.small.side)
      } else {
        title = measures.lifted
      }
    case .still, .looking:
      let below = measures.finding - measures.looking.middle
      mark = under(title + words, mark: measures.looking, below: below, parts: parts, end: end)
      middle = mark.map { $0.midY + below }
    case .waiting:
      let below = IntroductionLayout.underWaiting
      mark = under(title + words, mark: measures.waiting, below: below, parts: parts, end: end)
      middle = mark.map { $0.midY + below }
    case .hidden:
      break
    }
    let start = middle ?? title + words + measures.middle
    let lane = self.middle(inHalves: parts.inHalves, showsPicture: true)
    return IntroductionPlaces(
      mark: mark,
      title: across(self.words.middle, titleWidth(hasBack: parts.hasBack), down: title...title + parts.title),
      line: across(self.words, top: title + parts.title + measures.line, height: parts.line),
      middle: across(lane.centre, lane.room.width, down: clearOfFold(start...max(start, end), needs: parts.middle)),
      foot: foot,
      least: measures.lifted + words + measures.middle + min(parts.middle, IntroductionLayout.leastMiddle)
        + size.height - end
    )
  }

  // A low room on iOS: the mark and the words in its leading half, the middle over the foot in the other, both in the
  // middle of its height.
  private func beside(_ parts: IntroductionParts) -> IntroductionPlaces {
    let top = max(insets.top, measures.side)
    let down = top...max(top, size.height - footInset(hasQuiet: parts.hasQuiet))
    let group = group(
      parts,
      in: min(self.top(hasBack: parts.hasBack), down.upperBound)...down.upperBound,
      mark: besideMark(parts.mark),
      gap: measures.line,
      centre: down.middle
    )
    let gap = parts.middle > 0 ? IntroductionLayout.clear : 0
    let middle = min(parts.middle, max(0, down.length - gap - parts.foot))
    let start = down.middle - (middle + gap + parts.foot) / 2
    let words = parts.title + measures.line + parts.line + self.top(hasBack: parts.hasBack)
    let others = top + min(parts.middle, IntroductionLayout.leastMiddle) + gap + parts.foot
    return IntroductionPlaces(
      mark: group.mark,
      title: group.title,
      line: group.line,
      middle: across(column, top: start, height: middle),
      foot: across(column, top: start + middle + gap, height: parts.foot),
      least: max(words, others) + size.height - down.upperBound
    )
  }

  // The mark over the words, all in the middle of a stretch down the room, or the words alone where it doesn't fit.
  private func group(
    _ parts: IntroductionParts,
    in down: ClosedRange<CGFloat>,
    mark side: CGFloat?,
    gap: CGFloat,
    centre: CGFloat? = nil
  ) -> Group {
    let words = parts.title + gap + parts.line
    let over = side.map { $0 + IntroductionLayout.groupTitle } ?? 0
    let shown = over + words <= down.length ? over : 0
    let middle = centre ?? down.middle
    let top = max(down.lowerBound, min(down.upperBound - shown - words, middle - (shown + words) / 2))
    return Group(
      mark: shown > 0 ? side.map { mark(top + $0 / 2, side: $0) } : nil,
      title: across(self.words, top: top + shown, height: parts.title),
      line: across(self.words, top: top + shown + parts.title + gap, height: parts.line)
    )
  }

  // The mark between the words and what stands `below` its middle: where its measures have it, or as much higher as
  // that needs; nil where there is no room for it at all.
  private func under(
    _ words: CGFloat,
    mark place: IntroductionMeasures.Mark,
    below: CGFloat,
    parts: IntroductionParts,
    end: CGFloat
  ) -> CGRect? {
    let highest = words + IntroductionLayout.clear + place.side / 2
    let needs = parts.middle > 0 ? below + parts.middle : place.side / 2
    let middle = max(highest, min(place.middle, end - needs))
    return middle + needs <= end ? mark(middle, side: place.side) : nil
  }

  // The mark's side beside a page's middle.
  private func besideMark(_ mark: IntroductionFrameState.Mark) -> CGFloat? {
    switch mark {
    case .welcome: EchoLayout.square * IntroductionLayout.groupMark
    case .small: EchoLayout.square * IntroductionLayout.groupSmall
    case .still, .looking, .waiting: EchoLayout.square * IntroductionLayout.groupLooking
    case .hidden: nil
    }
  }

  private func foot(_ parts: IntroductionParts) -> CGRect {
    let bottom = size.height - footInset(hasQuiet: parts.hasQuiet)
    return across(column, top: bottom - parts.foot, height: parts.foot)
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
