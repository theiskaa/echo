import Foundation
import Security

/// Echo's signature as we sign it, and the checks the updater makes against it before it trusts a copy:
/// a Developer ID certificate Apple issued, Echo's bundle identifier, and our team, which the running
/// copy's own signed Info.plist names.
nonisolated struct CodeCheck: Sendable {
  // A team identifier: ten capital letters and digits.
  private static let teamLength = 10

  /// Our team.
  let team: String
  /// The requirement every copy of Echo meets, in the signing language.
  let requirement: String

  /// The check for copies signed by `team`.
  ///
  /// - Parameter team: Our team identifier; none, or one that isn't, makes no check.
  init?(team: String?) {
    guard let team, team.count == Self.teamLength,
      team.allSatisfy({ $0.isASCII && ($0.isUppercase || $0.isNumber) })
    else { return nil }
    self.team = team
    requirement = """
      anchor apple generic and identifier "\(Configuration.bundleID)" and certificate leaf[subject.OU] = "\(team)" \
      and certificate 1[field.1.2.840.113635.100.6.2.6] exists and certificate leaf[field.1.2.840.113635.100.6.1.13] \
      exists
      """
  }

  /// Checks that `app` is Echo, signed by us, every file in it sealed, as `codesign` checks it.
  ///
  /// - Parameter app: The app bundle.
  /// - Throws: ``UpdateFailure/invalid`` when it isn't.
  func verify(_ app: URL) async throws(UpdateFailure) {
    try await ChildProcess.run(
      "/usr/bin/codesign",
      ["--verify", "--deep", "--strict", "-R", "=" + requirement, app.path],
      failing: .invalid
    )
  }

  /// Whether `app` is Echo, signed by us, as ``verify(_:)`` checks it.
  func isSigned(_ app: URL) async -> Bool {
    do {
      try await verify(app)
      return true
    } catch { return false }
  }

  /// Checks that Gatekeeper lets `app` run: notarized, and signed with a Developer ID it trusts.
  ///
  /// - Parameter app: The app bundle.
  /// - Throws: ``UpdateFailure/invalid`` when it doesn't.
  static func assess(_ app: URL) async throws(UpdateFailure) {
    try await ChildProcess.run("/usr/sbin/spctl", ["--assess", "--type", "execute", app.path], failing: .invalid)
  }

  /// Checks that Gatekeeper lets `image` open: signed with a Developer ID it trusts.
  ///
  /// - Parameter image: The disk image.
  /// - Throws: ``UpdateFailure/invalid`` when it doesn't.
  static func assessImage(_ image: URL) async throws(UpdateFailure) {
    try await ChildProcess.run(
      "/usr/sbin/spctl",
      ["--assess", "--type", "open", "--context", "context:primary-signature", image.path],
      failing: .invalid
    )
  }

  /// Whether `app` is signed by us and is the very code this process runs: one reading of the app, checked against the
  /// requirement, whose code hash this process must have. This process is asked for by itself, never by its ID.
  ///
  /// - Parameter app: The installed app.
  /// - Returns: Whether both hold.
  @concurrent func runs(_ app: URL) async -> Bool {
    Self.runs(codeAt: app, meeting: requirement) { RunningCode.own() }
  }

  /// Whether `app` is signed by us and is the very code process `pid` runs. A copy of Echo that Launch Services
  /// opened, or that wrote its ID into a handshake, is known by that ID alone (``RunningCode/of(pid:)``); whichever
  /// process holds it as this is asked must run the code that was read from `app`, hash for hash.
  ///
  /// - Parameters:
  ///   - app: The installed app.
  ///   - pid: The process.
  /// - Returns: Whether both hold.
  @concurrent func runs(_ app: URL, pid: pid_t) async -> Bool {
    Self.runs(codeAt: app, meeting: requirement) { RunningCode.of(pid: pid) }
  }

  /// Whether the code at `app` meets `requirement` and is the very code a process runs: the hash of the one reading
  /// that was checked is the hash the process must have.
  ///
  /// - Parameters:
  ///   - app: The code on disk, an app or a bare executable.
  ///   - requirement: What the code on disk must meet, in the signing language.
  ///   - running: Finds the process's code, once the code on disk has passed.
  /// - Returns: Whether both hold.
  static func runs(codeAt app: URL, meeting requirement: String, by running: () -> RunningCode?) -> Bool {
    var disk: SecStaticCode?
    var signed: SecRequirement?
    // Unsafe: Security writes owned references into the locals, only during each call.
    guard unsafe SecStaticCodeCreateWithPath(app as CFURL, [], &disk) == errSecSuccess, let disk,
      unsafe SecRequirementCreateWithString(requirement as CFString, [], &signed) == errSecSuccess, let signed,
      SecStaticCodeCheckValidity(disk, [], signed) == errSecSuccess,
      let running = running(),
      let hash = Self.hash(of: disk)
    else { return false }
    return running.meets("cdhash H\"\(hash)\"")
  }

  private static func hash(of code: SecStaticCode) -> String? {
    var info: CFDictionary?
    // Unsafe: Security writes the signing information into the local strong reference.
    guard unsafe SecCodeCopySigningInformation(code, [], &info) == errSecSuccess,
      let unique = (info as? [String: Any])?[kSecCodeInfoUnique as String] as? Data
    else { return nil }
    return unique.hex
  }
}
