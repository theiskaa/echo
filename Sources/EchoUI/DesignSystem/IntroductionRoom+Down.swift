import SwiftUI

/// Where what stays put on every page stands, from the room's top to its foot.
extension IntroductionRoom {
  /// From the page's foot to the buttons'.
  ///
  /// - Parameter hasQuiet: Whether the main button has words under it.
  /// - Returns: How far up they stand.
  func footInset(hasQuiet: Bool) -> CGFloat {
    switch rules {
    case .mac: under + (keepsQuiet(hasQuiet) ? measures.foot : IntroductionLayout.macLowFoot)
    case .mobile: max(measures.foot, insets.bottom)
    }
  }

  /// Whether the foot keeps the place of the words under its main button, so that button stays where it is from page
  /// to page: always, but in a low window on the Mac without them.
  func keepsQuiet(_ hasQuiet: Bool) -> Bool {
    rules.pick(mac: hasQuiet || !isLow, mobile: true)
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
    return rules.pick(mac: min(measures.lifted, top), mobile: top)
  }

  /// Where Back stands: at the leading corner on iOS, and on the Mac level with the main button.
  ///
  /// - Parameter hasQuiet: Whether the main button has words under it.
  /// - Returns: Its leading and top edges.
  func back(hasQuiet: Bool) -> CGPoint {
    switch rules {
    case .mac:
      let words = keepsQuiet(hasQuiet) ? IntroductionLayout.quietHeight + IntroductionLayout.quietGap : 0
      let main = size.height - footInset(hasQuiet: hasQuiet) - words - ControlLayout.introductionButton / 2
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
