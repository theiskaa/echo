extension HomeState {
  /// The home as it stands beside the page, in a window with room for both. While a Mac is added, on the page for it or
  /// in a visit begun by a name typed or a code scanned, the list has no other way to add one: no Mac found nearby and
  /// no button. With no paired Mac the page always has all there is to do, the welcome or a Mac being paired, so the
  /// list only says what it will hold. Beside the page of a Mac found nearby, where pairing it is that page's button,
  /// the list has the Macs found, none of them the main thing to do, and the button at its foot. Beside a visit that
  /// has something to answer, and beside a Mac's page, which has a main button of its own, neither the card of the Mac
  /// opened last nor the note that Local Network is off is the main thing to do; and while the card's Mac is the one
  /// being opened it only says where that visit stands. Beside the visit it is open to, a Mac's card has no sign that a
  /// tap shows it, and nothing that leaves it.
  ///
  /// - Parameters:
  ///   - stage: What the page shows.
  ///   - adding: Whether the page for adding a Mac is chosen, whose place a visit begun there takes.
  /// - Returns: The home.
  public func beside(_ stage: MobileStageState, adding: Bool) -> HomeState {
    var home = self
    let isMacPage = if case .mac = stage { true } else { false }
    if isMacPage || stage.note != nil {
      home.last?.isPrimary = false
      home.localNetwork?.isPrimary = false
    }
    if stage.note != nil {
      home.last?.isQuiet = last?.isOpening == true
    }
    if stage == .picture || stage.note != nil {
      home.openNow?.expands = false
      home.openNow?.leave = nil
    }
    guard adding || empty != nil else {
      return home
    }
    home.empty = nil
    home.looking = nil
    if isMacPage {
      for index in home.nearby.indices {
        home.nearby[index].isPrimary = false
      }
      return home
    }
    home.waits = empty?.waits
    (home.add, home.addLabelled) = (nil, false)
    (home.nearbyHeading, home.nearby) = (nil, [])
    return home
  }
}
