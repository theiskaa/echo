import Carbon.HIToolbox
import EchoWire

/// The one reader of macOS's own system-wide shortcuts, as Keyboard Shortcuts in System Settings lists them, through
/// the public `CopySymbolicHotKeys`. Its header calls it not thread safe, so it is read on the main actor, and asks
/// that it be called only when needed, so it is read when something asks, never kept. Carbon's numbers stay here.
public enum SymbolicHotKeys {
  // Carbon's modifier bits, as macOS lists its shortcuts with them, and the modifiers each stands for.
  private static let carbonBits: [(bit: Int, modifier: Modifiers)] = [
    (cmdKey, .command), (shiftKey, .shift), (optionKey, .option), (controlKey, .control),
    (Int(kEventKeyModifierFnMask), .function),
  ]

  /// Every shortcut listed, on or off.
  ///
  /// - Returns: The shortcuts; nil when the list can't be read.
  @MainActor
  public static func read() -> [SymbolicHotKey]? {
    var listed: Unmanaged<CFArray>?
    // Unsafe: the array is written through a pointer to a local that outlives the call, and handed over retained.
    guard unsafe CopySymbolicHotKeys(&listed) == noErr,
      let entries = unsafe listed?.takeRetainedValue() as? [[String: Any]]
    else {
      return nil
    }
    return entries.compactMap { entry in
      guard let code = entry[kHISymbolicHotKeyCode as String] as? Int,
        let modifiers = entry[kHISymbolicHotKeyModifiers as String] as? Int
      else {
        return nil
      }
      let enabled = entry[kHISymbolicHotKeyEnabled as String] as? Bool == true
      return hotKey(code: code, carbon: modifiers, enabled: enabled)
    }
  }

  /// A shortcut as the list gives it, read once into a key and modifiers.
  ///
  /// - Parameters:
  ///   - code: The key's code; one past a key's, 65,535, for a shortcut with no key.
  ///   - carbon: Its modifiers, in Carbon's bits.
  ///   - enabled: Whether it is on.
  /// - Returns: The shortcut.
  static func hotKey(code: Int, carbon: Int, enabled: Bool) -> SymbolicHotKey {
    let key = code >= .zero && code < Int(UInt16.max) ? UInt16(code) : nil
    let modifiers = carbonBits.reduce(into: Modifiers()) { result, pair in
      if carbon & pair.bit != 0 {
        result.insert(pair.modifier)
      }
    }
    return SymbolicHotKey(code: key, modifiers: modifiers, enabled: enabled)
  }
}
