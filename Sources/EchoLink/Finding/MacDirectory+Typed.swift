extension MacDirectory {
  /// What a name or an address typed to add a Mac dials. A name of one label, as "Studio" or "Ada's MacBook Pro", is a
  /// Mac's on the local network and on a tailnet alike: where the last look heard it on this network it goes there, as
  /// a tailnet may not know it, and so it does with no tunnel up, as no tailnet can be asked; else to the tailnet, the
  /// one way to it from elsewhere. Never to both, as the first to answer would be the one paired.
  ///
  /// - Parameters:
  ///   - text: What was typed.
  ///   - hasTunnel: Whether a tunnel was up as last looked, which leads to a tailnet.
  /// - Returns: The address; nil when the text is none.
  public func address(typed text: String, hasTunnel: Bool) -> String? {
    guard let address = TypedAddress.address(text) else {
      return nil
    }
    let local = address + MacRoute.localSuffix
    if let heard = onNetwork.first(where: { $0.address.lowercased() == local }) {
      return heard.address
    }
    let isLabel = !address.contains { ".:".contains($0) }
    return isLabel && !hasTunnel ? local : address
  }
}
