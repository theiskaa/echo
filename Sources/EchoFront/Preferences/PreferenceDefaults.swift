import EchoModel

/// What the choices both front ends keep read as until the person makes them, each front end's own, the keys a
/// control shortcut kept from before can't be any more, and the front end's pages of the introduction.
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
  /// The front end's pages of the introduction, in order.
  package var introductionSteps: [IntroductionStep]
  /// Whether Echo was set up here before there was an introduction, so the person never sees it.
  package var usedBefore: Bool

  /// Makes the first values.
  ///
  /// - Parameters:
  ///   - saveEnergy: Whether Echo saves energy.
  ///   - zoomsToType: Whether typing into text too small to read zooms the picture in.
  ///   - controlShortcut: The shortcut that takes control and gives it back.
  ///   - systemKeeps: The shortcuts the system keeps for itself.
  ///   - ownKeys: The keys of Echo's own menus.
  ///   - ownChords: Echo's own shortcuts told by where their key is.
  ///   - introductionSteps: The front end's pages of the introduction.
  ///   - usedBefore: Whether Echo was set up here before there was an introduction; not, unless given.
  package init(
    saveEnergy: Bool,
    zoomsToType: Bool,
    controlShortcut: ControlShortcut,
    systemKeeps: Set<KeyChord>,
    ownKeys: Set<MenuChord>,
    ownChords: Set<KeyChord> = [],
    introductionSteps: [IntroductionStep],
    usedBefore: Bool = false
  ) {
    self.saveEnergy = saveEnergy
    self.zoomsToType = zoomsToType
    self.controlShortcut = controlShortcut
    self.systemKeeps = systemKeeps
    self.ownKeys = ownKeys
    self.ownChords = ownChords
    self.introductionSteps = introductionSteps
    self.usedBefore = usedBefore
  }
}
