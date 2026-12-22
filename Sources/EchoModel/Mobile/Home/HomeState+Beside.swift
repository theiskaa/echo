extension HomeState {
  /// The home as it stands beside the page, in a window with room for both. Beside the page for adding a Mac the list
  /// has no other way to add one: no Mac found nearby and no button. With no paired Mac the page always has all there
  /// is to do, the welcome or a Mac being paired, so the list only says what it will hold. Beside the page of a Mac
  /// found nearby, where pairing it is that page's button, the list has the Macs found, none of them the main thing to
  /// do, and the button at its foot.
  ///
  /// - Parameter stage: What the page shows.
  /// - Returns: The home.
  public func beside(_ stage: MobileStageState) -> HomeState {
    let adds = if case .add = stage { true } else { false }
    guard adds || empty != nil else {
      return self
    }
    var home = self
    home.empty = nil
    home.looking = nil
    if case .mac = stage {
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
