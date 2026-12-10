import Carbon.HIToolbox

/// The one reader of macOS's own system-wide shortcuts, as Keyboard Shortcuts in System Settings lists them, through
/// the public `CopySymbolicHotKeys`. Its header calls it not thread safe, so it is read on the main actor, and asks
/// that it be called only when needed, so it is read when something asks, never kept.
public enum SymbolicHotKeys {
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
      return SymbolicHotKey(code: code, modifiers: modifiers, enabled: enabled)
    }
  }
}
