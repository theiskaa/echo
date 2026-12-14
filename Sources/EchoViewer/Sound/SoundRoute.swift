import EchoLink
import EchoWire

/// Which profile to ask for, from the way the link went as it connected: the richest on a local network, less over a
/// tailnet, mono on cellular, and the poor path's where the way can't be told.
enum SoundRoute {
  /// The profile to ask for.
  ///
  /// - Parameters:
  ///   - interface: The kind of interface the link went over as it connected, nil where unknown.
  ///   - overTailnet: Whether the other Mac's address is a tailnet one, nil where unknown.
  /// - Returns: The profile.
  static func profile(interface: LinkInterface?, overTailnet: Bool?) -> SoundProfile {
    switch (interface, overTailnet) {
    case (.cellular, _): .cellular
    case (_, true): .tailnet
    case (.wifi, false), (.wired, false): .local
    default: .poorPath
    }
  }
}
