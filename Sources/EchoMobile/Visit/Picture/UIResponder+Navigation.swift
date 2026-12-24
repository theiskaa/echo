#if os(iOS)
  import UIKit

  extension UIResponder {
    /// The outermost navigation it is in, which goes back a page: one column wide the split view may nest one in
    /// another.
    var navigation: UINavigationController? {
      sequence(first: self) { $0.next }
        .compactMap { $0 as? UINavigationController }
        .last
    }
  }
#endif
