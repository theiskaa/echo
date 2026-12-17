/// What the choices both front ends keep read as until the person makes them, each front end's own, and the keys a
/// control shortcut kept from before can't be any more.
package struct PreferenceDefaults: Sendable {
  /// Whether Echo saves energy.
  package var saveEnergy: Bool
  /// Whether typing into text too small to read zooms the picture in.
  package var zoomsToType: Bool
  /// The shortcut that takes control and gives it back.
  package var controlShortcut: ControlShortcut
  /// The shortcuts the system keeps for itself, which a kept control shortcut can't be.
  package var systemKeeps: Set<KeyChord>
  /// The keys of Echo's own menus, which a kept control shortcut can't be either.
  package var ownKeys: Set<MenuChord>
  /// Echo's own shortcuts told by where their key is, which a kept control shortcut can't be either.
  package var ownChords: Set<KeyChord>

  /// Makes the first values.
  ///
  /// - Parameters:
  ///   - saveEnergy: Whether Echo saves energy.
  ///   - zoomsToType: Whether typing into text too small to read zooms the picture in.
  ///   - controlShortcut: The shortcut that takes control and gives it back.
  ///   - systemKeeps: The shortcuts the system keeps for itself.
  ///   - ownKeys: The keys of Echo's own menus.
  ///   - ownChords: Echo's own shortcuts told by where their key is.
  package init(
    saveEnergy: Bool,
    zoomsToType: Bool,
    controlShortcut: ControlShortcut,
    systemKeeps: Set<KeyChord>,
    ownKeys: Set<MenuChord>,
    ownChords: Set<KeyChord> = []
  ) {
    self.saveEnergy = saveEnergy
    self.zoomsToType = zoomsToType
    self.controlShortcut = controlShortcut
    self.systemKeeps = systemKeeps
    self.ownKeys = ownKeys
    self.ownChords = ownChords
  }
}
