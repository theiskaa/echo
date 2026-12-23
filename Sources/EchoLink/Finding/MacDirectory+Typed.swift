extension MacDirectory {
  /// What a name or an address typed to add a Mac dials. A name of one label, as "Studio" or "Ada's MacBook Pro", is a
  /// Mac's on the local network and on a tailnet alike: where the last look heard it on this network it goes there, as
  /// a tailnet may not know it, and else to the tailnet, the one way to it from elsewhere. Never to both, as the first
  /// to answer would be the one paired.
  ///
  /// - Parameter text: What was typed.
  /// - Returns: The address; nil when the text is none.
  public func address(typed text: String) -> String? {
    TypedAddress.address(text)
      .map { address in
        let local = address + MacRoute.localSuffix
        return onNetwork.first { $0.address.lowercased() == local }?.address ?? address
      }
  }
}
