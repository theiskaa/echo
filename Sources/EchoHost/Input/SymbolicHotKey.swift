import Carbon.HIToolbox
import EchoWire

/// One of macOS's own system-wide shortcuts, as `CopySymbolicHotKeys` lists it: its key, its modifiers in Carbon's
/// bits, and whether it is on. The list says nothing of which shortcut it is.
public struct SymbolicHotKey: Equatable, Sendable {
  // Carbon's modifier bits, as macOS lists its shortcuts with them, and the modifiers each stands for.
  private static let carbonBits: [(bit: Int, modifier: Modifiers)] = [
    (cmdKey, .command), (shiftKey, .shift), (optionKey, .option), (controlKey, .control),
    (Int(kEventKeyModifierFnMask), .function),
  ]

  /// The key's code; one past a key's, 65,535, for a shortcut with no key.
  public let code: Int
  /// The modifiers, in Carbon's bits.
  public let modifiers: Int
  /// Whether it is on.
  public let enabled: Bool

  /// A shortcut as listed.
  ///
  /// - Parameters:
  ///   - code: The key's code.
  ///   - modifiers: The modifiers, in Carbon's bits.
  ///   - enabled: Whether it is on.
  public init(code: Int, modifiers: Int, enabled: Bool) {
    self.code = code
    self.modifiers = modifiers
    self.enabled = enabled
  }

  /// Carbon's modifier bits as the modifiers they stand for, fn included.
  ///
  /// - Parameter carbon: The bits.
  /// - Returns: The modifiers.
  public static func modifiers(_ carbon: Int) -> Modifiers {
    carbonBits.reduce(into: Modifiers()) { result, pair in
      if carbon & pair.bit != 0 {
        result.insert(pair.modifier)
      }
    }
  }
}
