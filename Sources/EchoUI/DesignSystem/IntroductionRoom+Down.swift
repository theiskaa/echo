import SwiftUI

/// Where what stays put on every page stands, from the room's top to its foot.
extension IntroductionRoom {
  /// From the room's foot to its buttons', on every page the same.
  var footInset: CGFloat {
    switch rules {
    case .mac: under + measures.foot
    case .mobile: max(measures.foot, insets.bottom)
    }
  }

  /// Where the step marks start, near the window's foot; nil where there is no room for them, as in a window lower
  /// than the Mac's box, and on iOS, whose pages have none.
  var steps: CGFloat? {
    rules.pick(mac: isLow ? nil : size.height - IntroductionLayout.stepsFoot, mobile: nil)
  }

  /// The lowest a page's first words may start as they give way to what is under them: under the window's buttons, or
  /// under Back.
  func top(hasBack: Bool) -> CGFloat {
    switch rules {
    case .mac: WindowChrome.titleBand
    case .mobile:
      hasBack ? backTop + IntroductionLayout.back + Spacing.s : max(insets.top, measures.side)
    }
  }

  /// Where the title starts on a page that scrolls as a whole, where there is no mark: under Back.
  func scrolledTop(hasBack: Bool) -> CGFloat {
    let top = top(hasBack: hasBack)
    return rules.pick(mac: min(measures.title, top), mobile: top)
  }

  /// Where Back stands, its leading and top edges: at the leading corner on iOS, and on the Mac level with the main
  /// button.
  var back: CGPoint {
    switch rules {
    case .mac:
      let words = IntroductionLayout.quietGap + IntroductionLayout.quietHeight
      let main = size.height - footInset - words - ControlLayout.introductionButton / 2
      return CGPoint(x: span.lowerBound, y: main - IntroductionLayout.back / 2)
    case .mobile:
      return CGPoint(x: span.lowerBound, y: backTop)
    }
  }

  private var backTop: CGFloat {
    max(measures.back, insets.top)
  }

  /// Under the Mac's box, to the window's foot.
  private var under: CGFloat {
    max(0, (size.height - IntroductionLayout.box.height) / 2)
  }

  /// Across the room, the fold, where there is one.
  var foldAcross: CGRect? {
    fold.flatMap { $0.height > $0.width ? nil : $0 }
  }
}
