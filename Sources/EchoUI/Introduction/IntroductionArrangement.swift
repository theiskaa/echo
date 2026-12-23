import SwiftUI

/// Puts an introduction page's parts where its room has them (``IntroductionRoom/places(for:)``), from how tall each
/// draws. It asks for no less than the page needs, so a room without that gets the page that scrolls instead.
struct IntroductionArrangement: Layout {
  /// One of a page's parts.
  enum Part {
    case mark
    case title
    case line
    case middle
    case foot
  }

  let room: IntroductionRoom
  let frame: IntroductionFrameState
  let isPairing: Bool
  let inHalves: Bool

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    CGSize(width: room.size.width, height: max(room.size.height, room.places(for: parts(of: subviews)).least))
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    let parts = parts(of: subviews)
    let places = room.places(for: parts)
    for view in subviews {
      let place =
        switch view[Key.self] {
        case .mark: places.mark ?? unseenMark(parts)
        case .title: places.title
        case .line: places.line
        case .middle: places.middle
        case .foot: places.foot
        }
      let width =
        switch view[Key.self] {
        case .title: balanced(view, in: place.width)
        case .line: balanced(view, in: lineWidth)
        case .mark, .middle, .foot: place.width
        }
      view.place(
        at: CGPoint(x: bounds.minX + place.midX, y: bounds.minY + place.minY),
        anchor: .top,
        proposal: ProposedViewSize(width: width, height: place.height)
      )
    }
  }

  // How tall every part draws, in the width it has.
  private func parts(of subviews: Subviews) -> IntroductionParts {
    func height(_ part: Part, _ width: CGFloat) -> CGFloat {
      let view = subviews.first { $0[Key.self] == part }
      return view.map { self.height(of: $0, in: width) } ?? 0
    }
    var parts = IntroductionParts(
      mark: frame.mark,
      isWelcome: isWelcome,
      inHalves: inHalves,
      hasBack: frame.back != nil,
      hasQuiet: frame.quiet != nil,
      title: height(.title, room.titleWidth(hasBack: frame.back != nil)),
      line: height(.line, lineWidth),
      middle: height(.middle, room.middle(inHalves: inHalves, showsPicture: true).room.width),
      foot: height(.foot, room.column.length)
    )
    // Beside the words the middle stands with the foot in the middle of the height, so what counts is how tall it is
    // once its picture has given way.
    if room.isBeside, let middle = subviews.first(where: { $0[Key.self] == .middle }) {
      let place = room.places(for: parts).middle
      parts.middle = middle.sizeThatFits(ProposedViewSize(place.size)).height
    }
    return parts
  }

  private var isWelcome: Bool {
    frame.step == .welcome && !isPairing
  }

  private var lineWidth: CGFloat {
    room.lineWidth(welcome: isWelcome)
  }

  private func height(of view: LayoutSubview, in width: CGFloat) -> CGFloat {
    view.sizeThatFits(ProposedViewSize(width: width, height: nil)).height
  }

  // The least width that words take as many rows in as in `width`, to a point, so their rows are of a length.
  private func balanced(_ view: LayoutSubview, in width: CGFloat) -> CGFloat {
    let tall = height(of: view, in: width)
    var fits = width
    var short = width / 2
    while fits - short > 1 {
      let half = (fits + short) / 2
      if height(of: view, in: half) > tall {
        short = half
      } else {
        fits = half
      }
    }
    return fits
  }

  // Where a hidden mark waits, so it fades in and out in its place. One the room has no place for has no size.
  private func unseenMark(_ parts: IntroductionParts) -> CGRect {
    let none = CGRect(x: room.words.middle, y: room.measures.title, width: 0, height: 0)
    guard frame.mark == .hidden else {
      return none
    }
    var parts = parts
    parts.mark = isPairing ? .waiting : .looking
    parts.middle = 0
    return room.places(for: parts).mark ?? none
  }

  fileprivate struct Key: LayoutValueKey {
    static let defaultValue = Part.middle
  }
}

extension View {
  /// Says which of an introduction page's parts this is.
  func introductionPart(_ part: IntroductionArrangement.Part) -> some View {
    layoutValue(key: IntroductionArrangement.Key.self, value: part)
  }
}
