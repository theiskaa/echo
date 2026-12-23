import SwiftUI

/// Puts an introduction page's parts but its foot where its room has them (``IntroductionRoom/places(for:)``), from how
/// tall each draws. It is offered the room over the foot, and asks for no less of it than the page needs, so a room
/// without that gets the page that scrolls instead.
struct IntroductionArrangement: Layout {
  /// One of a page's parts.
  enum Part {
    case mark
    case title
    case line
    case middle
  }

  let room: IntroductionRoom
  /// Whether the page is the welcome.
  let isWelcome: Bool
  let hasBack: Bool
  let inHalves: Bool

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    let foot = proposal.height.map(self.foot) ?? IntroductionLayout.leastFoot
    let least = room.places(for: parts(of: subviews, foot: foot)).least - foot - room.footInset
    return CGSize(width: room.size.width, height: max(proposal.height ?? 0, least))
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    let places = room.places(for: parts(of: subviews, foot: foot(under: bounds.height)))
    for view in subviews {
      let place =
        switch view[Key.self] {
        case .mark: places.mark ?? CGRect(x: places.title.midX, y: places.title.minY, width: 0, height: 0)
        case .title: places.title
        case .line: places.line
        case .middle: places.middle
        }
      view.place(
        at: CGPoint(x: bounds.minX + place.midX, y: bounds.minY + place.minY),
        anchor: .top,
        proposal: ProposedViewSize(width: view[Key.self] == .line ? lineWidth : place.width, height: place.height)
      )
    }
  }

  // How tall the foot is, from the room over it.
  private func foot(under height: CGFloat) -> CGFloat {
    max(IntroductionLayout.leastFoot, room.size.height - room.footInset - height)
  }

  // How tall every part draws, in the width it has.
  private func parts(of subviews: Subviews, foot: CGFloat) -> IntroductionParts {
    func height(_ part: Part, _ width: CGFloat) -> CGFloat {
      subviews.first { $0[Key.self] == part }?
        .sizeThatFits(ProposedViewSize(width: width, height: nil))
        .height ?? 0
    }
    return IntroductionParts(
      isWelcome: isWelcome,
      inHalves: inHalves,
      hasBack: hasBack,
      title: height(.title, room.titleWidth(hasBack: hasBack)),
      line: height(.line, lineWidth),
      middle: height(.middle, room.middle(inHalves: inHalves, showsPicture: true).room.width),
      foot: foot
    )
  }

  private var lineWidth: CGFloat {
    room.lineWidth(welcome: isWelcome)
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
