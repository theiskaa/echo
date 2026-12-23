import SwiftUI

/// The motion of the Mac the introduction draws, and of its pages as they leave the window.
extension Motion {
  /// The pointer coming onto the drawn Mac once Echo may move it.
  static let drawnPointer = Animation.spring(duration: 0.8, bounce: 0.1)
  /// The veil lifting off its screen once Echo may see it.
  static let drawnVeil = strong(0.5)
  /// By how much of a page's way back into the card its words are gone: on ``slide``, 0.15 s.
  static let drawnBackWords = 0.75
}
