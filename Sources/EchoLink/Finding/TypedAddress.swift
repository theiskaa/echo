import Foundation
import Network

/// What a person may type to add a Mac: a MagicDNS or bare name, a `.local` name, or an IPv4 or IPv6 address, the IPv6
/// one with or without brackets. A colon is only ever part of an IPv6 address, so a name with one is never let through.
public enum TypedAddress {
  private static let longestLabel = 63
  private static let brackets = CharacterSet(charactersIn: "[]")

  /// The text as an address to dial, without the spaces around it, a name's last dot or an address's brackets, and
  /// lowercased; nil when it is none, such as a name with an empty label, a label that starts or ends with `-`, or
  /// numbers no IPv4 address reads.
  ///
  /// - Parameter text: What was typed.
  /// - Returns: The address, or nil.
  public static func address(_ text: String) -> String? {
    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.contains(":") else {
      let bare = trimmed.trimmingCharacters(in: brackets)
      return IPv6Address(bare) == nil ? nil : bare.lowercased()
    }
    let name = trimmed.hasSuffix(".") ? String(trimmed.dropLast()) : trimmed
    guard let host = FoundMac.host(name) else {
      return nil
    }
    let labels = host.split(separator: ".", omittingEmptySubsequences: false)
    let isLabels = labels.allSatisfy { label in
      !label.isEmpty && label.count <= longestLabel && label.first != "-" && label.last != "-"
    }
    let isNumbers = labels.allSatisfy { $0.allSatisfy(\.isNumber) }
    return isLabels && (!isNumbers || IPv4Address(host) != nil) ? host : nil
  }
}
