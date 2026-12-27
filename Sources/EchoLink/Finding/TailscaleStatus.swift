import Foundation

/// What `tailscale status --json` says that Echo reads: this Mac's own entry and its peers. Each field optional: one
/// peer without one must not leave the whole tailnet unlisted.
struct TailscaleStatus: Decodable {
  /// One device on the tailnet.
  struct Device: Decodable {
    enum CodingKeys: String, CodingKey {
      case dnsName = "DNSName"
      case system = "OS"
      case online = "Online"
      case addresses = "TailscaleIPs"
      case owner = "UserID"
      case tags = "Tags"
    }

    let dnsName: String?
    let system: String?
    let online: Bool?
    let addresses: [String]?
    /// The Tailscale user the device is signed in as or, for a tagged device, the one who created it.
    let owner: Int64?
    /// The device's tags: a tagged device belongs to the tailnet, not to a person, whoever made it.
    let tags: [String]?

    /// Whether the device is a person's own: signed in as a user, with no tags.
    var personalOwner: Int64? {
      guard let owner, owner != 0, tags?.isEmpty ?? true else {
        return nil
      }
      return owner
    }
  }

  enum CodingKeys: String, CodingKey {
    case own = "Self"
    case peers = "Peer"
  }

  /// This Mac.
  let own: Device?
  /// The other devices, by Tailscale's own key.
  let peers: [String: Device]?

  /// Reads the command's output, saying in the log what kind of error kept it from being read: never the output, nor
  /// where in it, as both name the person's devices.
  ///
  /// - Parameter output: The output of `tailscale status --json`.
  /// - Returns: The status, or nil when the output isn't one.
  static func read(_ output: Data) -> TailscaleStatus? {
    let decoder = JSONDecoder()
    do {
      return try decoder.decode(TailscaleStatus.self, from: output)
    } catch {
      Log.link.error("Tailscale's answer couldn't be read: \(kind(of: error), privacy: .public)")
      return nil
    }
  }

  private static func kind(of error: any Error) -> String {
    switch error as? DecodingError {
    case .typeMismatch(let type, _): "a value isn't the \(type) expected"
    case .valueNotFound(let type, _): "a \(type) is missing"
    default: "it isn't a status"
    }
  }
}
