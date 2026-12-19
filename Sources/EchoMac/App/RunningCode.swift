import Foundation
import Security

/// The signed code a process runs, as the kernel vouches for it, for a check against a requirement in the signing
/// language.
nonisolated struct RunningCode {
  private let code: SecCode

  /// This process's own code, asked for by itself: no process ID, which another process could come to hold, names it.
  ///
  /// - Returns: The code, or nil when Security can't give it.
  static func own() -> RunningCode? {
    var code: SecCode?
    // Unsafe: Security writes the code object through a pointer to `code`, which lives for the call.
    guard unsafe SecCodeCopySelf([], &code) == errSecSuccess, let code else {
      return nil
    }
    return RunningCode(code: code)
  }

  /// The code process `pid` runs now. An ID names a process only while it lives, and may name another later: this is
  /// for callers whose source gives nothing firmer, an event's poster and a running application, and what it finds
  /// vouches only for whoever holds the ID as it is checked.
  ///
  /// - Parameter pid: The process's ID.
  /// - Returns: The code, or nil when no such process runs signed code.
  static func of(pid: pid_t) -> RunningCode? {
    var code: SecCode?
    // Unsafe: Security writes the code object through a pointer to `code`, which lives for the call.
    let found = unsafe SecCodeCopyGuestWithAttributes(nil, [kSecGuestAttributePid: pid] as CFDictionary, [], &code)
    guard found == errSecSuccess, let code else {
      return nil
    }
    return RunningCode(code: code)
  }

  /// Whether the code, valid as it runs, meets a requirement.
  ///
  /// - Parameter requirement: The requirement, in the signing language.
  /// - Returns: Whether it does; false when the requirement can't be read.
  func meets(_ requirement: String) -> Bool {
    var parsed: SecRequirement?
    // Unsafe: Security writes the requirement through a pointer to `parsed`, which lives for the call.
    guard unsafe SecRequirementCreateWithString(requirement as CFString, [], &parsed) == errSecSuccess, let parsed
    else {
      return false
    }
    return SecCodeCheckValidity(code, [], parsed) == errSecSuccess
  }
}
