import EchoLink

/// What one look heard, in counts only, never a name or an address: how this network's browse went and how many
/// adverts came, and what each Mac found answered, or that it wasn't asked, by where it was found. Logged as the look
/// ends, so a Mac heard but not listed says which step failed.
package struct LookReport: Equatable, Sendable {
  // What a Mac found and never asked says.
  private static let notAsked = "not asked"

  /// How this network's browse went.
  package let browse: NearbyLook.Browse
  // The other Macs' adverts heard on this network, also those with no host to dial.
  private let adverts: Int
  // What each advert with a host to dial answered, or that it wasn't asked.
  private let fromNetwork: [String]
  // What each Mac the tailnet listed, and not heard on this network, answered, or that it wasn't asked.
  private let fromTailnet: [String]
  // What the other addresses asked answered: paired Macs where they were last opened, and their routes.
  private let elsewhere: [String]

  /// The report of a look: each Mac found is counted once for each list it came on, this network before the
  /// tailnet, by what its address answered.
  ///
  /// - Parameters:
  ///   - directory: The look's directory, with the tailnet's list it found.
  ///   - network: What the look heard on this network.
  ///   - answers: What each address asked answered.
  package init(directory: MacDirectory, network: NearbyLook, answers: [String: ProbeAnswer]) {
    let heard = Set(network.macs.map(\.address))
    let listed = directory.onTailnet.filter { !heard.contains($0.address) }
    let found = heard.union(listed.map(\.address))
    browse = network.browse
    adverts = network.adverts
    fromNetwork = network.macs.map { answers[$0.address]?.said ?? Self.notAsked }
    fromTailnet = listed.map { answers[$0.address]?.said ?? Self.notAsked }
    elsewhere = answers.filter { !found.contains($0.key) }
      .map(\.value.said)
  }

  /// The report as the finding log keeps it.
  package var line: String {
    let heard =
      switch browse {
      case .underWay(let after): "under way after \(Int(after / .milliseconds(1))) ms"
      case .held: "held by Local Network, its alert not answered"
      case .refused: "Local Network refused"
      case .failed(let why): "failed: \(why)"
      }
    return """
      Look: this network \(heard), \(adverts) adverts, \(Self.counted("to ask", fromNetwork)); \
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
