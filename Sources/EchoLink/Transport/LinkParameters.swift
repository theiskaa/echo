import Foundation
import Network
import Security

/// How both Macs set up QUIC: one port, Echo's ALPN, this Mac's certificate, and a check of the other's key.
enum LinkParameters {
  static let port: UInt16 = 7678
  // Never versioned: a Mac of another version must still connect, so the hello can say it runs another version.
  static let alpn = "echo"
  // How long a connection has to open its three lanes: a working Mac does it in one round trip, so this only bounds
  // one that connected and then said nothing.
  static let laneLimit = Duration.seconds(5)
  // Two-way streams the other Mac may have open at once: the three lanes and a transfer each way, with room to spare.
  // Network's default is 8; after those, it grants a new stream only as an earlier one is let go, one at a time, and
  // a larger allowance buys no more at once (macOS 26.2 and 27, loopback and Wi-Fi). Below macOS 27 the accepting side
  // keeps every stream, as `SideHold` says, and raises the allowance by one itself as each side stream's transfer
  // ends: 200 streams opened one after another in 71 ms with every one kept (loopback, macOS 27), where keeping
  // without raising stopped at the 8th. Where nothing is kept Network's own grants are enough.
  static let streams = 16
  // How long opening a side stream may take before its transfer fails and the session goes on: a round trip's grant
  // on the worst Wi-Fi measured (p95 150 ms, a few hundred in its bad moments), well past. On one such link the grant
  // stopped coming for good after some thousands of streams, which only this bounds.
  static let sideLimit = Duration.seconds(2)
  // The largest datagram frame this Mac takes, offered as the connection is made: QUIC's smallest packet, which every
  // path Echo crosses carries, and more than the longest datagram Echo sends (``Datagrams/longest``). A Mac that offers
  // them connects as before to one that doesn't, and a side that wasn't offered them can't open their channel (macOS
  // 27, loopback), so a build from before is untouched.
  static let datagramFrame = 1_200

  /// The parameters both sides use: QUIC with this Mac's certificate, a check of the other's key and datagrams offered,
  /// marked as interactive video so the network schedules it ahead of bulk traffic.
  ///
  /// - Parameters:
  ///   - identity: This Mac's certificate.
  ///   - accepts: Whether the other Mac's key may connect, asked during the handshake.
  /// - Returns: The parameters.
  static func parameters(
    _ identity: Identity,
    accepts: @escaping @Sendable (KeyHash) async -> Bool
  ) -> NWParametersBuilder<QUIC> {
    NWParametersBuilder<QUIC>.parameters {
      QUIC(alpn: [alpn])
        .initialMaxBidirectionalStreams(streams)
        .maxDatagramFrameSize(datagramFrame)
        .tls.localIdentity(identity.tls)
        .tls.peerAuthentication(.required)
        .tls.certificateValidator { _, trust in
          guard let key = peer(in: trust) else {
            return false
          }
          return await accepts(key)
        }
    }
    .serviceClass(.interactiveVideo)
  }

  /// Fires `ending` once a connection's state says it is over.
  ///
  /// - Parameters:
  ///   - state: The connection's new state.
  ///   - ending: Its ending.
  static func report(_ state: NetworkChannel<QUIC>.State, to ending: Ending) {
    switch state {
    case .failed, .cancelled:
      ending.finish()
    default:
      break
    }
  }

  /// A connection's QUIC, which gives the other Mac's key and what a datagram may carry, and takes pings and grants of
  /// streams: nil before the connection is made and once it is gone.
  ///
  /// Always asked for here, never of the connection's own properties for the same, which stop the process where this is
  /// nil: every one of them on macOS 26.2, and the key's on 27.0.1 too. Network drops it as a connection is cancelled,
  /// while the handlers of its streams still run: a shared Mac on 26.2 stopped so as a stream arrived (2026-12-19).
  static func quic(of connection: NetworkConnection<QUIC>) -> NWProtocolQUIC.Metadata? {
    connection.metadata(definition: NWProtocolQUIC.definition) as? NWProtocolQUIC.Metadata
  }

  /// The other Mac's key, once the handshake is done, as it is when a stream has come; nil before it and once the
  /// connection is gone.
  static func peer(of connection: NetworkConnection<QUIC>) -> KeyHash? {
    guard let quic = quic(of: connection) else {
      return nil
    }
    var key: KeyHash?
    sec_protocol_metadata_access_peer_certificate_chain(quic.securityProtocolMetadata) { certificate in
      if key == nil {
        // Unsafe: `sec_certificate_copy_ref` hands back one retain, which `takeRetainedValue` takes over.
        let reference = unsafe sec_certificate_copy_ref(certificate)
        key = KeyHash(of: unsafe reference.takeRetainedValue())
      }
    }
    return key
  }

  private static func peer(in trust: sec_trust_t) -> KeyHash? {
    // Unsafe: `sec_trust_copy_ref` hands back one retain, which `takeRetainedValue` takes over.
    let reference = unsafe sec_trust_copy_ref(trust)
    let chain = SecTrustCopyCertificateChain(unsafe reference.takeRetainedValue()) as? [SecCertificate]
    return chain?.first.flatMap(KeyHash.init(of:))
  }
}
