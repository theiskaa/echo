import Foundation

/// A Mac asking to pair, as the person at the shared Mac sees it.
public struct PairingRequest: Equatable, Sendable {
  /// The asking Mac's name.
  public let name: String
  /// What tells this request from every other, so an answer reaches only the one it was given to: the code's digits,
  /// or a fresh number after a scan.
  public let id: String
  /// The code both Macs show, or nil for a device that scanned this Mac's code: its scan stood for the comparison.
  public let code: PairingCode?

  /// Creates the request of a Mac that shows a code to compare.
  ///
  /// - Parameters:
  ///   - name: The asking Mac's name.
  ///   - code: The code both Macs show.
  public init(name: String, code: PairingCode) {
    self.name = name
    id = code.digits
    self.code = code
  }

  /// Creates the request of a device that scanned this Mac's code, with nothing to compare.
  ///
  /// - Parameter name: The asking device's name.
  public init(scanned name: String) {
    self.name = name
    id = UUID().uuidString
    code = nil
  }
}
