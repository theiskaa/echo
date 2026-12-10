import CoreGraphics
import EchoUI

/// When the system's magnifier shows over the picture: while a finger's hold presses in Touch mode, from its button
/// going down to the lift, over the finger, so the end of a drag is aimed at the Mac's pixels under it. Never in
/// Trackpad mode, whose pointer isn't under the finger. Pure.
nonisolated struct LoupeTrigger {
  /// What the magnifier does.
  enum Step: Equatable {
    /// It shows over this point of the stage.
    case show(CGPoint)
    /// It follows the finger to this point.
    case move(CGPoint)
    /// It goes.
    case hide
  }

  private var showing = false

  /// A hold pressed.
  ///
  /// - Parameters:
  ///   - point: Where the finger is, in the stage's points.
  ///   - mode: How a finger points.
  /// - Returns: The step; none in Trackpad mode.
  mutating func pressed(at point: CGPoint, mode: TouchMode) -> Step? {
    guard mode == .touch else {
      return nil
    }
    showing = true
    return .show(point)
  }

  /// The holding finger moved.
  ///
  /// - Parameter point: Where it is, in the stage's points.
  /// - Returns: The step; none while nothing shows.
  func moved(to point: CGPoint) -> Step? {
    showing ? .move(point) : nil
  }

  /// The hold lifted or was cancelled, or everything was let go.
  ///
  /// - Returns: The step; none while nothing shows.
  mutating func lifted() -> Step? {
    defer { showing = false }
    return showing ? .hide : nil
  }
}
