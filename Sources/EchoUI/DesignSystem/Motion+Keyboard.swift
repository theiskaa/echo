import SwiftUI

extension Motion {
  /// How long a spring with no bounce runs before what is left of its travel is a thousandth, in its responses: the
  /// remaining share of such a spring, (1 + 2πt / response) e^(-2πt / response), is a thousandth at 1.47 responses.
  static let keyboardSettle = 1.47

  /// What stands on Echo's keyboard moving with it as it comes, goes or changes height, over the duration and on the
  /// curve the keyboard's own notification tells, so the keys row and the picture's room ride its top. The keyboard's
  /// own curve, the one UIKit gives no name, is a spring with no bounce that has a thousandth of its travel left as its
  /// duration ends: measured frame by frame against the keyboard, it fits no ease and no other spring as well. The
  /// curves UIKit names are taken as they are. Reduce Motion keeps it: the keyboard still slides then, and what stands
  /// on it goes with it rather than ahead of it.
  ///
  /// - Parameters:
  ///   - duration: How long the keyboard takes, in seconds, as it tells.
  ///   - curve: Its curve, as UIKit's animation curve's raw value.
  /// - Returns: The animation; nil for a change with no duration, which is taken at once.
  public static func keyboard(duration: Double, curve: Int) -> Animation? {
    guard duration > 0 else {
      return nil
    }
    switch curve {
    case 0:
      return .easeInOut(duration: duration)
    case 1:
      return .easeIn(duration: duration)
    case 2:
      return .easeOut(duration: duration)
    case 3:
      return .linear(duration: duration)
    default:
      return .spring(duration: keyboardResponse(duration), bounce: .zero)
    }
  }

  /// The response of the spring with no bounce the zoom to type moves on, in seconds: the one Echo's keyboard rises on,
  /// from the duration it last told (``keyboardResponse(_:)``), so the picture zooms as the keyboard rises, as one;
  /// the zoom's own settle (``zoomSettle``) before it has told one.
  ///
  /// - Parameter duration: How long Echo's keyboard last took to come or go, in seconds, as it told; nil for none yet.
  /// - Returns: The response, in seconds.
  public static func typingSettle(keyboard duration: Double?) -> Double {
    guard let duration, duration > 0 else {
      return zoomSettle
    }
    return keyboardResponse(duration)
  }

  /// What the window takes the zoom to type on, as the picture settles on the same spring
  /// (``typingSettle(keyboard:)``).
  ///
  /// - Parameter duration: How long Echo's keyboard last took to come or go, in seconds, as it told; nil for none yet.
  /// - Returns: The animation.
  public static func typingSpring(keyboard duration: Double?) -> Animation {
    .spring(duration: typingSettle(keyboard: duration), bounce: .zero)
  }

  /// The response of the keyboard's own spring that comes to rest, but for a thousandth of its travel, in `duration`.
  ///
  /// - Parameter duration: How long the keyboard takes, in seconds, as it tells.
  /// - Returns: The spring's response, in seconds.
  static func keyboardResponse(_ duration: Double) -> Double {
    duration / keyboardSettle
  }
}
