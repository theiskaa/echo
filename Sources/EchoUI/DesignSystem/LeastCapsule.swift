import SwiftUI

/// A capsule about the middle of the rect it is drawn in, at least `least` wide and tall however small that rect is:
/// where a control is narrower than it is tall, it takes a touch as a round button of its height does, and takes no
/// more room for it.
struct LeastCapsule: InsettableShape {
  let least: CGFloat
  private var inset: CGFloat = 0

  /// Creates the capsule.
  ///
  /// - Parameter least: Its least width and height, before any inset.
  init(least: CGFloat) {
    self.least = least
  }

  func path(in rect: CGRect) -> Path {
    let width = max(rect.width, least) - inset * 2
    let height = max(rect.height, least) - inset * 2
    let room = CGRect(x: rect.midX - width / 2, y: rect.midY - height / 2, width: width, height: height)
    return Capsule()
      .path(in: room)
  }

  func inset(by amount: CGFloat) -> LeastCapsule {
    var inset = self
    inset.inset += amount
    return inset
  }
}
