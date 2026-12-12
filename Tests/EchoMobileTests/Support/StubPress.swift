#if os(iOS)
  import UIKit

  /// A press as UIKit hands one to the view taking the keys. Only the system makes a real one, so this one says what
  /// a test gives it.
  final class StubPress: UIPress {
    private let pressed: UIKey?
    private let time: TimeInterval

    /// Creates the press.
    ///
    /// - Parameters:
    ///   - key: Its key; nil for a press that is no key's, as a remote's button.
    ///   - time: When, in seconds since the device started.
    init(_ key: UIKey?, at time: TimeInterval = .zero) {
      pressed = key
      self.time = time
      super.init()
    }

    override var key: UIKey? {
      pressed
    }

    override var timestamp: TimeInterval {
      time
    }
  }
#endif
