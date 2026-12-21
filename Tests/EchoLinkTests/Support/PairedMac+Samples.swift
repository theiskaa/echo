import Foundation

@testable import EchoLink

extension PairedMac {
  static func sample(_ name: String, at address: String? = nil, keyByte: UInt8, mayConnectHere: Bool = true)
    -> PairedMac
  {
    PairedMac(
      name: name,
      address: address ?? name,
      key: KeyHash(bytes: Data(repeating: keyByte, count: 32)),
      mayConnectHere: mayConnectHere
    )
  }
}
