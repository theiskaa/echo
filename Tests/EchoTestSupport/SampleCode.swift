import EchoLink
import EchoWire
import Foundation

/// A pairing code made the real way from fixed keys and values: "599397".
public enum SampleCode {
  /// The code.
  public static let code = PairingCode(
    host: KeyHash.sample("host key"),
    viewer: KeyHash.sample("viewer key"),
    hostValue: PairingBytes(InlineArray { UInt8($0) }),
    viewerValue: PairingBytes(InlineArray { UInt8(32 + $0) })
  )
}
