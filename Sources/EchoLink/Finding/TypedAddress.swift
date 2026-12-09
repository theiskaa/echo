import Foundation
import Network

/// What a person may type to add a Mac: a MagicDNS or bare name, a `.local` name, or an IPv4 or IPv6 address. A colon
/// is only ever part of an IPv6 address, so a name with one is never let through.
public enum TypedAddress {
  /// The text as an address to dial, without the spaces around it and lowercased, or nil when it is none.
  ///
  /// - Parameter text: What was typed.
  /// - Returns: The address, or nil.
  public static func address(_ text: String) -> String? {
    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard trimmed.contains(":") else {
      return FoundMac.host(trimmed)
    }
    return IPv6Address(trimmed) == nil ? nil : trimmed.lowercased()
  }
}
