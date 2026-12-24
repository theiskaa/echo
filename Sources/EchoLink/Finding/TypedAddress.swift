import Foundation
import Network

/// What a person may type to add a Mac: a MagicDNS or bare name, a `.local` name, the name the Mac shows for itself, as
/// "Ada's MacBook Pro", or an IPv4 or IPv6 address, the IPv6 one with or without a pair of brackets. A colon is only
/// ever part of an IPv6 address, so a name with one is never let through.
public enum TypedAddress {
  private static let longestLabel = 63

  /// The text as an address to dial, without the spaces around it, a name's last dot or an address's brackets, and
  /// lowercased; the name a Mac shows for itself as the one label Tailscale and the Mac both make of it, which goes out
  /// as ``MacDirectory/address(typed:hasTunnel:)`` says. Nil when it is none, such as a name with an empty label, a
  /// label that starts or ends with `-`, or numbers no IPv4 address reads.
  ///
  /// - Parameter text: What was typed.
  /// - Returns: The address, or nil.
  public static func address(_ text: String) -> String? {
    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.contains(":") else {
      let bare = if let inside = trimmed.wholeMatch(of: /\[(.+)\]/) { String(inside.1) } else { trimmed }
      return IPv6Address(bare) == nil ? nil : bare.lowercased()
    }
    let name = trimmed.hasSuffix(".") ? String(trimmed.dropLast()) : trimmed
    guard let host = FoundMac.host(name) ?? label(name) else {
      return nil
    }
    let labels = host.split(separator: ".", omittingEmptySubsequences: false)
    let isLabels = labels.allSatisfy { label in
      !label.isEmpty && label.count <= longestLabel && label.first != "-" && label.last != "-"
    }
    let isNumbers = labels.allSatisfy { $0.allSatisfy(\.isNumber) }
    return isLabels && (!isNumbers || IPv4Address(host) != nil) ? host : nil
  }

  /// Whether the text is an address or may be one once more is typed, as at a name's hyphen or an IPv6 address's first
  /// colon, so nobody is told halfway through one that it is none.
  ///
  /// - Parameter text: What was typed so far.
  /// - Returns: Whether it is, or may be.
  public static func isBegun(by text: String) -> Bool {
    // Numbers with dots go on as an IPv4 address alone, and each beginning of one reads as one.
    let isNumbers = text.wholeMatch(of: /[0-9.]+/) != nil
    let endings = isNumbers ? [""] : ["", "a", ":a", "::a", "]", "a]", ":a]", "::a]"]
    return endings.contains { address(text + $0) != nil }
  }

  /// Whether the text is what a person typed for the Mac dialled at `dialled`: that address, or the name it has on the
  /// local network.
  ///
  /// - Parameters:
  ///   - text: What was typed.
  ///   - dialled: The address dialled.
  /// - Returns: Whether it is.
  public static func names(_ text: String, dialled: String) -> Bool {
    address(text)
      .map { [$0, $0 + MacRoute.localSuffix].contains(dialled.lowercased()) } ?? false
  }

  // The label of a Mac that shows this name, as macOS makes it for the local network (mDNSResponder's
  // ConvertUTF8PstringToRFC1034HostLabel) and Tailscale for a tailnet: its apostrophes dropped, its words joined by a
  // hyphen, as the number in the brackets of a second "Ada's MacBook Pro (2)" is. Nil with anything else in it, such as
  // an accent or a dot, which isn't surely that Mac's.
  private static func label(_ shown: String) -> String? {
    let words = shown.lowercased()
      .filter { !"'\u{2019}".contains($0) }
      .split { $0.isWhitespace || "()".contains($0) }
    let isPlain = words.allSatisfy { $0.wholeMatch(of: /[a-z0-9]([a-z0-9-]*[a-z0-9])?/) != nil }
    let label = words.joined(separator: "-")
    return isPlain && label.contains(/[a-z]/) ? label : nil
  }
}
