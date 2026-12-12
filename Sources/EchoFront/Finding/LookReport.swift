import EchoLink

/// What one look heard, in counts only, never a name or an address: how this network's browse went and how many
/// adverts came, how many Macs the tailnet listed, and what each address asked answered, by where it was found. Logged
/// as the look ends, so a Mac heard but not listed says which step failed.
package struct LookReport: Equatable, Sendable {
  /// How this network's browse went.
  package var browse: NearbyLook.Browse
  /// The adverts heard on this network.
  package var adverts: Int
  /// The Macs the tailnet listed.
  package var onTailnet: Int
  /// What the addresses heard on this network answered.
  package var fromNetwork: [ProbeAnswer]
  /// What the addresses the tailnet listed answered.
  package var fromTailnet: [ProbeAnswer]
  /// What the other addresses answered: paired Macs where they were last opened, and their routes.
  package var elsewhere: [ProbeAnswer]

  /// The report of a look: each address asked is counted once, under where it was found, this network before the
  /// tailnet.
  ///
  /// - Parameters:
  ///   - directory: The look's directory, with the lists it found.
  ///   - browse: How this network's browse went.
  ///   - answers: What each address asked answered.
  package init(directory: MacDirectory, browse: NearbyLook.Browse, answers: [String: ProbeAnswer]) {
    let network = Set(directory.onNetwork.map(\.address))
    let tailnet = Set(directory.onTailnet.map(\.address))
    self.browse = browse
    adverts = directory.onNetwork.count
    onTailnet = directory.onTailnet.count
    fromNetwork = answers.filter { network.contains($0.key) }
      .map(\.value)
    fromTailnet = answers.filter { !network.contains($0.key) && tailnet.contains($0.key) }
      .map(\.value)
    elsewhere = answers.filter { !network.contains($0.key) && !tailnet.contains($0.key) }
      .map(\.value)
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
      Look: this network \(heard), \(adverts) adverts, \(Self.counted(fromNetwork)); tailnet \(onTailnet), \
      \(Self.counted(fromTailnet)); elsewhere \(Self.counted(elsewhere))
      """
  }

  // "asked 3: 1 no answer in time, 2 sharing", each answer once, by name.
  private static func counted(_ answers: [ProbeAnswer]) -> String {
    guard !answers.isEmpty else {
      return "asked none"
    }
    let kinds = Dictionary(grouping: answers, by: \.said)
      .sorted { $0.key < $1.key }
      .map { "\($0.value.count) \($0.key)" }
    return "asked \(answers.count): " + kinds.joined(separator: ", ")
  }
}
