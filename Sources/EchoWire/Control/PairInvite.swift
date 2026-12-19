/// The viewer's proof that it read the code the shared Mac shows, sent in place of its commitment when it holds an
/// invite for that Mac's key. The invite's secret itself is never sent.
public struct PairInvite: WireMessage {
  static let kind: UInt8 = 25

  /// HMAC-SHA256, keyed with the invite's secret, over both Macs' key hashes as the handshake proved them.
  public var proof: PairingBytes

  /// Creates the message.
  ///
  /// - Parameter proof: The proof made from the invite's secret.
  public init(proof: PairingBytes) {
    self.proof = proof
  }

  init(from reader: inout ByteReader) throws(WireError) {
    proof = try PairingBytes(from: &reader)
  }

  func write(to writer: inout ByteWriter) {
    proof.write(to: &writer)
  }
}
