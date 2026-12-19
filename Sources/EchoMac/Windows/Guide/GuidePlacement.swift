import CoreGraphics
import EchoUI

/// Where the guide's card sits: beside System Settings' window, tops aligned, or at the screen's left while it shows
/// none; and how it gets there from where it is. Pure geometry, in AppKit's coordinates.
enum GuidePlacement {
  /// How the card gets to its place.
  enum Move: Equatable {
    /// It is there.
    case stay
    /// It takes the place at once.
    case jump
    /// It glides there.
    case glide
  }

  /// Where the card's frame starts beside System Settings' window, tops aligned: at its right where the screen leaves
  /// room, else at its left, else at the screen's left edge, over System Settings' sidebar rather than its list;
  /// always within the screen.
  ///
  /// - Parameters:
  ///   - card: The card's size.
  ///   - settings: System Settings' window frame.
  ///   - visible: The visible frame of the screen holding most of it.
  /// - Returns: The card's origin.
  static func beside(card: CGSize, settings: CGRect, visible: CGRect) -> CGPoint {
    let right = settings.maxX + GuideLayout.besideGap
    let left = settings.minX - GuideLayout.besideGap - card.width
    let x =
      if right + card.width <= visible.maxX {
        right
      } else if left >= visible.minX {
        left
      } else {
        visible.minX + GuideLayout.asideGap
      }
    return within(CGPoint(x: x, y: settings.maxY - card.height), card: card, visible: visible)
  }

  /// Where the card's frame starts while System Settings shows no window: at the screen's left, halfway down.
  ///
  /// - Parameters:
  ///   - card: The card's size.
  ///   - visible: The screen's visible frame.
  /// - Returns: The card's origin.
  static func aside(card: CGSize, visible: CGRect) -> CGPoint {
    let origin = CGPoint(x: visible.minX + GuideLayout.asideGap, y: visible.midY - card.height / 2)
    return within(origin, card: card, visible: visible)
  }

  /// How the card goes from where it is to its place.
  ///
  /// - Parameters:
  ///   - from: The card's origin now.
  ///   - to: Its place.
  /// - Returns: Stay under ``GuideLayout/slack``, jump within ``GuideLayout/jump``, else glide.
  static func move(from: CGPoint, to: CGPoint) -> Move {
    let distance = hypot(to.x - from.x, to.y - from.y)
    return if distance < GuideLayout.slack {
      .stay
    } else if distance <= GuideLayout.jump {
      .jump
    } else {
      .glide
    }
  }

  private static func within(_ origin: CGPoint, card: CGSize, visible: CGRect) -> CGPoint {
    CGPoint(
      x: min(max(origin.x, visible.minX), visible.maxX - card.width),
      y: min(max(origin.y, visible.minY), visible.maxY - card.height)
    )
  }
}
