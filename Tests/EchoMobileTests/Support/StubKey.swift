#if os(iOS)
  import UIKit

  /// A key as UIKit hands one to the view taking the keys. Only the system makes a real one, so this one says what a
  /// test gives it.
  final class StubKey: UIKey {
    private let usage: UIKeyboardHIDUsage
    private let flags: UIKeyModifierFlags
    private let typed: String
    private let unmodified: String

    /// Creates the key.
    ///
    /// - Parameters:
    ///   - usage: The key's HID usage.
    ///   - flags: The modifiers held.
    ///   - typed: What it types with those modifiers.
    ///   - unmodified: What it types with none.
    init(_ usage: UIKeyboardHIDUsage, _ flags: UIKeyModifierFlags = [], typed: String = "", unmodified: String = "") {
      self.usage = usage
      self.flags = flags
      self.typed = typed
      self.unmodified = unmodified
      super.init()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
      nil
    }

    override var keyCode: UIKeyboardHIDUsage {
      usage
    }

    override var modifierFlags: UIKeyModifierFlags {
      flags
    }

    override var characters: String {
      typed
    }

    override var charactersIgnoringModifiers: String {
      unmodified
    }
  }
#endif
