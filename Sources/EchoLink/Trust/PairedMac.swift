import EchoWire

/// Another Mac this one is paired with.
public struct PairedMac: Equatable, Sendable, Codable {
  /// Its name, as people call it.
  public var name: String
  /// Where to reach it: a host name or address; nil for a Mac that has only connected to this one.
  public var address: String?
  /// Its key's hash, which a connection must present.
  public var key: KeyHash
  /// Whether it may connect to this Mac: only when the person here allowed it, never because this Mac connected
  /// to it.
  public var mayConnectHere: Bool
  /// Whether, connected here, it may control this Mac as well as watch it.
  public var mayControl: Bool
  /// Whether, connected here, it may hear what this Mac plays, as the person here answered; nil until they did, which
  /// counts as no.
  public var mayHear: Bool?
  /// Whether, connected here, it may unlock this Mac from its lock screen, typing its password there, as the person
  /// here allowed in Settings; never unless it may control this Mac too.
  public var mayUnlock = false
  /// Its own ways into the tailnet, as it said in the last session this Mac opened there; kept apart from `address`.
  public var routes: [TailnetRoute] = []
  /// What kind of device it said it is as it last connected here; nil for one that never did, or was saved before
  /// devices said.
  public var device: ViewerKind?

  /// Creates a paired Mac.
  ///
  /// - Parameters:
  ///   - name: Its name.
  ///   - address: A host name or address, or nil when it was the one connecting.
  ///   - key: Its key's hash.
  ///   - mayConnectHere: Whether the person here allowed it to connect.
  ///   - mayControl: Whether it may control this Mac too.
  ///   - device: What kind of device it said it is, if it connected here.
  public init(
    name: String,
    address: String?,
    key: KeyHash,
    mayConnectHere: Bool,
    mayControl: Bool = true,
    device: ViewerKind? = nil
  ) {
    self.name = name
    self.address = address
    self.key = key
    self.mayConnectHere = mayConnectHere
    self.mayControl = mayControl
    self.device = device
  }

  /// Reads a saved Mac; a list saved before it said whether a Mac may control lets it, as it could then, one saved
  /// before sound leaves the person here to answer, one saved before unlocking lets no Mac unlock this one, as nobody
  /// here allowed it, one saved before routes, or with routes that can't be read,
  /// holds none, which the Mac's next session says again, and one saved before devices said their kind, or of a kind
  /// a later version added, holds none, which its next hello here says.
  ///
  /// - Throws: When the saved Mac isn't readable.
  public init(from decoder: any Decoder) throws {
    let values = try decoder.container(keyedBy: CodingKeys.self)
    name = try values.decode(String.self, forKey: .name)
    address = try values.decodeIfPresent(String.self, forKey: .address)
    key = try values.decode(KeyHash.self, forKey: .key)
    mayConnectHere = try values.decode(Bool.self, forKey: .mayConnectHere)
    mayControl = try values.decodeIfPresent(Bool.self, forKey: .mayControl) ?? true
    mayHear = try values.decodeIfPresent(Bool.self, forKey: .mayHear)
    mayUnlock = try values.decodeIfPresent(Bool.self, forKey: .mayUnlock) ?? false
    routes = (try? values.decodeIfPresent([TailnetRoute].self, forKey: .routes)) ?? []
    device = try? values.decodeIfPresent(ViewerKind.self, forKey: .device)
  }
}
