import SwiftUI

/// The room an introduction page is drawn in, and the measures it has there: on the Mac a box in the middle of the
/// window, and on iOS what the drawn rooms say of one between them. Nothing asks which device it is. Pure.
struct IntroductionRoom: Equatable, Sendable {
  let size: CGSize
  /// What the system keeps clear at the room's edges, inside `size`.
  let insets: EdgeInsets
  /// The fold of a device partly open, in the room, with its margins.
  let fold: CGRect?
  let rules: IntroductionRules
  /// Where a page's parts stand here.
  let measures: IntroductionMeasures

  /// Creates the room.
  ///
  /// - Parameters:
  ///   - size: Its size, to the screen's or the window's edges.
  ///   - insets: What the system keeps clear at its edges.
  ///   - folds: Where the display divides, in the room.
  ///   - rules: Whose measures it follows.
  init(size: CGSize, insets: EdgeInsets = EdgeInsets(), folds: [CGRect] = [], rules: IntroductionRules = .here) {
    self.size = size
    self.insets = insets
    self.fold = folds.first
    self.rules = rules
    self.measures =
      switch rules {
      case .mac: Self.mac(size)
      case .mobile: Self.mobile(size)
      }
  }

  /// The room of a view as large as its window but for the safe area.
  ///
  /// - Parameters:
  ///   - window: The view.
  ///   - rules: Whose measures it follows.
  init(_ window: GeometryProxy, rules: IntroductionRules) {
    let insets = window.safeAreaInsets
    self.init(
      size: CGSize(
        width: window.size.width + insets.leading + insets.trailing,
        height: window.size.height + insets.top + insets.bottom
      ),
      insets: insets,
      folds: window.reserved(divisionsOnly: true)
        .map { $0.offsetBy(dx: insets.leading, dy: insets.top) },
      rules: rules
    )
  }

  /// Whether it is wide, as an iPad's and an open iPhone Duo's: its middle is then a column narrower than the room.
  var isWide: Bool {
    size.width >= IntroductionLayout.wideFrom
  }

  /// Whether it is too low for a page as drawn: on the Mac, lower than the box; on iOS, as a phone on its side.
  var isLow: Bool {
    switch rules {
    case .mac: size.height < IntroductionLayout.box.height
    case .mobile: size.height < IntroductionLayout.lowUnder
    }
  }

  /// Whether a page's mark, which moves while Echo connects, has room over the words: not in the Mac's low window.
  var hasSmallMark: Bool {
    rules.pick(mac: !isLow, mobile: true)
  }

  /// Whether the words stand in the leading half and the middle and the foot in the other.
  var isBeside: Bool {
    rules.pick(mac: false, mobile: isLow)
  }

  private static func mac(_ size: CGSize) -> IntroductionMeasures {
    let box = IntroductionLayout.box
    var measures = IntroductionLayout.mac
      .lowered(by: max(0, (size.height - box.height) / 2))
    measures.side += max(0, (size.width - box.width) / 2)
    if size.height < box.height {
      measures.title = IntroductionLayout.macLowTitle
      measures.middle = IntroductionLayout.macLowMiddle
      measures.foot = IntroductionLayout.macLowFoot
    }
    return measures
  }

  private static func mobile(_ size: CGSize) -> IntroductionMeasures {
    let wide = size.width >= IntroductionLayout.wideFrom
    let low = wide ? IntroductionLayout.inside : IntroductionLayout.cover
    let tall = wide ? IntroductionLayout.iPad : IntroductionLayout.iPhone
    let from = wide ? IntroductionLayout.insideHeight : IntroductionLayout.coverHeight
    let to = wide ? IntroductionLayout.iPadHeight : IntroductionLayout.iPhoneHeight
    let share = min(1, max(0, (size.height - from) / (to - from)))
    let drop = max(0, size.height - to) * IntroductionLayout.tallerShare
    var measures = low.mixed(with: tall, by: share)
      .lowered(by: drop)
    // On an iPhone Back goes down with the mark it is level with; in a wide room it stands at the corner, far from it.
    measures.back += wide ? 0 : drop
    return measures
  }
}
