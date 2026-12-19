import EchoLink

/// What one look heard, in counts only, never a name or an address: how this network's browse went, what each advert
/// heard led to, and what each Mac the tailnet listed answered, or that it wasn't asked. Logged as the look ends, so a
/// Mac heard but not listed says which step failed. An advert absent from it says only that this look didn't hear it.
package struct LookReport: Equatable, Sendable {
  // What a Mac found and never asked says.
  private static let notAsked = "not asked"
  // What an advert with no host to dial says.
  private static let noHost = "no host"

  /// How this network's browse went.
  package let browse: NearbyLook.Browse
  // What each advert heard on this network led to: what its address answered, that it wasn't asked, or that it gave
  // no host to dial.
  private let fromNetwork: [String]
  // Whether more adverts came than a look keeps.
  private let tooMany: Bool
  // What each Mac the tailnet listed, and not heard on this network, answered, or that it wasn't asked.
  private let fromTailnet: [String]
  // What the other addresses asked answered: paired Macs where they were last opened, and their routes.
  private let elsewhere: [String]

  /// The report of a look: each advert heard is counted once, by what its address answered, and each Mac the tailnet
  /// listed that no advert gave, by what its address answered.
  ///
  /// - Parameters:
  ///   - directory: The look's directory, with the tailnet's list it found.
  ///   - network: What the look heard on this network.
  ///   - answers: What each address asked answered.
  init(directory: MacDirectory, network: NearbyLook, answers: [String: ProbeAnswer]) {
    let heard = Set(network.macs.map(\.address) + network.adverts.compactMap(\.self))
    let listed = directory.onTailnet.filter { !heard.contains($0.address) }
    let found = heard.union(listed.map(\.address))
    browse = network.browse
    tooMany = network.tooMany
    fromNetwork = network.adverts.map { address in
      address.map { answers[$0]?.said ?? Self.notAsked } ?? Self.noHost
    }
    fromTailnet = listed.map { answers[$0.address]?.said ?? Self.notAsked }
    elsewhere = answers.filter { !found.contains($0.key) }
      .map(\.value.said)
  }

  /// The report as the finding log keeps it.
  var line: String {
    let heard =
      switch browse {
      case .underWay(let after): "under way after \(Int(after / .milliseconds(1))) ms"
      case .held: "held by Local Network, its alert not answered"
      case .refused: "Local Network refused"
      case .failed(let why): "failed: \(why)"
      }
    let adverts = Self.counted("adverts", fromNetwork) + (tooMany ? ", more not kept" : "")
    return """
      Look: this network \(heard), \(adverts); \
      \(Self.counted("tailnet", fromTailnet)); \(Self.counted("elsewhere asked", elsewhere))
      """
  }

  // "tailnet 3: 1 no answer in time, 2 sharing", each answer once, by name, or "tailnet 0".
  private static func counted(_ label: String, _ said: [String]) -> String {
    guard !said.isEmpty else {
      return "\(label) 0"
    }
    let kinds = Dictionary(grouping: said) { $0 }
      .sorted { $0.key < $1.key }
      .map { "\($0.value.count) \($0.key)" }
    return "\(label) \(said.count): " + kinds.joined(separator: ", ")
  }
}
