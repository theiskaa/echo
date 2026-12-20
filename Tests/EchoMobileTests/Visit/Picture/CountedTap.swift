#if os(iOS)
  import UIKit

  // A tap that counts the times it is turned off, as cutting it short does.
  final class CountedTap: UITapGestureRecognizer {
    private(set) var offs = 0

    override var isEnabled: Bool {
      didSet {
        if !isEnabled {
          offs += 1
        }
      }
    }
  }
#endif
