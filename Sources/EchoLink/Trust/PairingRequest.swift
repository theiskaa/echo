import EchoWire
import Foundation

/// A Mac asking to pair, as the person at the shared Mac sees it.
public struct PairingRequest: Equatable, Sendable {
  /// The asking device's name.
  public let name: String
  /// What kind of device it said it is.
  public let device: ViewerKind
  /// What tells this request from every other, so an answer reaches only the one it was given to: the code's digits,
  /// or a fresh number after a scan.
  public let id: String
  /// The code both Macs show, or nil for a device that scanned this Mac's code: its scan stood for the comparison.
  public let code: PairingCode?

  /// Creates the request of a device that shows a code to compare.
  ///
  /// - Parameters:
  ///   - name: The asking device's name.
  ///   - code: The code both show.
  ///   - device: What kind of device it said it is.
  public init(name: String, code: PairingCode, device: ViewerKind) {
    self.name = name
    self.device = device
    id = code.digits
    self.code = code
  }

  /// Creates the request of a device that scanned this Mac's code, with nothing to compare.
  ///
  /// - Parameters:
  ///   - name: The asking device's name.
  ///   - device: What kind of device it said it is.
  public init(scanned name: String, device: ViewerKind) {
    self.name = name
    self.device = device
    id = UUID().uuidString
    code = nil
  }
}
